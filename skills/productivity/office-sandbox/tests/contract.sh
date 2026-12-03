#!/bin/sh
# Contract test for office-run: runs the real launcher against the real docker
# daemon and checks isolation behaviour, never the text of the docker flags.
# Usage: OFFICE_SANDBOX_IMAGE=<image> sh tests/contract.sh
# The image defaults to the launcher's own default. Exit status: 0 when every
# check passes, 1 otherwise.
set -u

here=$(cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
launcher=$here/../scripts/office-run
image=${OFFICE_SANDBOX_IMAGE:-ghcr.io/quokkify/office-sandbox:office}
label=org.quokkify.office-sandbox.contract
probe_image=office-run-contract-probe:$$
bad_host=unix:///nonexistent
failures=0

# The scratch area sits under $HOME so that a jobs directory wrongly accepted
# as $HOME (or a parent of it) would let a run through, and the rows that
# forbid it can tell the difference.
scratch=$(mktemp -d "$HOME/.office-contract.XXXXXX") || exit 1
scratch=$(cd -P -- "$scratch" && /bin/pwd -P) || exit 1
cleanup() {
  docker rmi -f "$probe_image" >/dev/null 2>&1
  rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

jobs=$scratch/jobs
OFFICE_JOBS_DIR=$jobs
export OFFICE_JOBS_DIR
job=$jobs/job
outside=$scratch/outside
out=$scratch/out
err=$scratch/err
mkdir "$jobs" "$job" "$outside" || exit 1

pass() { printf 'ok   %s\n' "$1"; }
fail() {
  printf 'FAIL %s (exit %s)\n' "$1" "$rc"
  sed 's/^/     | /' "$err"
  failures=$((failures + 1))
}
check() {
  name=$1
  shift
  if "$@"; then pass "$name"; else fail "$name"; fi
}

# launch ARGS...: run the launcher in the background so its pid is known,
# then wait for it. Sets pid and rc; stdout and stderr go to $out and $err.
launch() {
  sh "$launcher" "$@" >"$out" 2>"$err" &
  pid=$!
  wait "$pid"
  rc=$?
}
# launch_nodocker ARGS...: the same with an unreachable docker daemon, so
# any attempt to start a container fails with 125 instead of running.
launch_nodocker() {
  DOCKER_HOST=$bad_host sh "$launcher" "$@" >"$out" 2>"$err"
  rc=$?
}
no_container() {
  [ -z "$(docker ps -aq --filter "name=office-run-$1-")" ]
}
is_linux() { [ "$(uname -s)" = Linux ]; }
skip() { printf 'SKIP %s\n' "$1"; }
upper() { printf '%s' "$1" | tr '[:lower:]' '[:upper:]'; }

# 1. The image passes its own self-test.
launch "$job" -- office-selftest
check 'office-selftest exits 0' [ "$rc" = 0 ]

# 2. The command runs as the caller, never as root.
launch "$job" -- id -u
uid_ok() { [ "$rc" = 0 ] && [ "$(cat "$out")" = "$(id -u)" ] && [ "$(cat "$out")" != 0 ]; }
check 'container uid equals caller uid and is not 0' uid_ok

# 3. There is no network.
launch "$job" -- python -c "import socket; socket.create_connection(('192.0.2.1', 80), 2)"
network_ok() { [ "$rc" = 1 ] && grep -q 'Network is unreachable' "$err"; }
check 'network connection fails' network_ok

# 4. The root filesystem is read-only.
launch "$job" -- touch /usr/x
readonly_ok() { [ "$rc" = 1 ] && grep -q 'Read-only file system' "$err"; }
check 'write to /usr fails' readonly_ok

# 5. /data is the job directory, writable, owned by the caller on Linux.
launch "$job" -- touch /data/out.txt
data_ok() {
  [ "$rc" = 0 ] && [ -f "$job/out.txt" ] || return 1
  if is_linux; then [ -n "$(find "$job/out.txt" -prune -user "$(id -u)")" ]; fi
}
check 'file written to /data appears in JOBDIR' data_ok
rm -f -- "$job/out.txt"

# 6. The timeout is enforced from outside and leaves no container.
start=$(date +%s)
launch --timeout 2 "$job" -- sleep 30
elapsed=$(($(date +%s) - start))
timeout_ok() {
  [ "$rc" = 124 ] && grep -q 'timed out after 2s' "$err" &&
    [ "$elapsed" -lt 20 ] && no_container "$pid"
}
check 'timeout gives 124 and removes the container' timeout_ok

# 7. The memory limit kills an allocation beyond it.
launch --memory 64m "$job" -- python -c "b=bytearray(300<<20)"
memory_ok() { [ "$rc" = 137 ] && grep -q 'out of memory' "$err"; }
check 'allocation beyond --memory gives 137' memory_ok

# 7b. The same timeout holds when it fires around container start-up.
for attempt in 1 2 3; do
  start=$(date +%s)
  launch --timeout 1 "$job" -- sleep 30
  elapsed=$(($(date +%s) - start))
  early_ok() { [ "$rc" = 124 ] && [ "$elapsed" -lt 10 ] && no_container "$pid"; }
  check "--timeout 1 gives 124 within 10s (attempt $attempt)" early_ok
done

# 8. Job directories outside the jobs directory, or unsafe, are refused
# before docker is touched: an unreachable daemon would give 125 instead.
ln -s "$job" "$jobs/link"
mkdir "$jobs/a,b" "$outside/sub"
ln -s "$outside" "$job/escape"
for bad in / "$HOME" "$HOME/." "$(dirname -- "$HOME")" "$jobs/link" \
  "$jobs/missing" "$jobs/a,b" "$jobs" "$jobs/." "$outside" "$job/escape/sub"; do
  launch_nodocker "$bad" -- true
  check "JOBDIR '$bad' is refused with 2" [ "$rc" = 2 ]
done
for root in "$HOME" / "$(dirname -- "$HOME")"; do
  OFFICE_JOBS_DIR=$root DOCKER_HOST=$bad_host sh "$launcher" "$job" -- true >"$out" 2>"$err"
  rc=$?
  check "OFFICE_JOBS_DIR '$root' is refused with 2" [ "$rc" = 2 ]
done

# 8b. Case variants name the same directory on a case-insensitive filesystem.
home_up=$(upper "$HOME")
if [ "$home_up" != "$HOME" ] && [ -d "$home_up" ] && [ "$home_up" -ef "$HOME" ]; then
  parent_up=$(upper "$(dirname -- "$HOME")")
  for bad in "$home_up" "$parent_up"; do
    launch_nodocker "$bad" -- true
    check "case variant JOBDIR '$bad' is refused with 2" [ "$rc" = 2 ]
  done
  # JOBDIR spelled the same way, so only an identity check refuses it.
  OFFICE_JOBS_DIR=$home_up DOCKER_HOST=$bad_host sh "$launcher" "$(upper "$job")" -- true >"$out" 2>"$err"
  rc=$?
  check "case variant OFFICE_JOBS_DIR '$home_up' is refused with 2" [ "$rc" = 2 ]
  mkdir "$jobs/casejob"
  launch "$(upper "$jobs/casejob")" -- touch /data/out.txt
  case_ok() { [ "$rc" = 0 ] && [ -f "$jobs/casejob/out.txt" ]; }
  check 'case variant of a valid JOBDIR works' case_ok
else
  skip "case-variant rows: the filesystem holding $HOME is case-sensitive"
fi

# 8c. --timeout and --memory are bounded.
for bad in '--timeout 0' '--timeout 1801' '--timeout 5x' \
  '--memory 100g' '--memory 32m' '--memory 768'; do
  # shellcheck disable=SC2086 # split the option from its value on purpose
  launch_nodocker $bad "$job" -- true
  check "'$bad' is refused with 2" [ "$rc" = 2 ]
done

# 9. The separator is mandatory.
launch_nodocker "$job" true
check 'missing -- is refused with 2' [ "$rc" = 2 ]

# 10. Spaces and non-ASCII characters in JOBDIR work.
odd=$jobs/'job с пробелом'
mkdir "$odd"
launch "$odd" -- touch /data/out.txt
odd_ok() { [ "$rc" = 0 ] && [ -f "$odd/out.txt" ]; }
check 'JOBDIR with space and Cyrillic works' odd_ok

# 11. Concurrent runs do not interfere: one watchdog kills only its container.
sh "$launcher" --timeout 2 "$job" -- sleep 5 >/dev/null 2>"$err" &
p1=$!
sh "$launcher" "$job" -- sleep 5 >/dev/null 2>"$scratch/err2" &
p2=$!
wait "$p1"
rc1=$?
wait "$p2"
rc2=$?
rc="$rc1/$rc2"
check 'concurrent runs: timed-out one 124, other 0' [ "$rc" = 124/0 ]

# 12. An unreachable docker gives 125 and a single line of explanation.
launch_nodocker "$job" -- true
docker_down_ok() { [ "$rc" = 125 ] && [ "$(wc -l <"$err")" -eq 1 ]; }
check 'unreachable docker gives 125 with one stderr line' docker_down_ok

# 13. An image with another contract number is refused.
rc=build
if printf 'FROM %s\nLABEL %s=999\n' "$image" "$label" |
  docker build -q -t "$probe_image" - >/dev/null 2>"$err"; then
  OFFICE_SANDBOX_IMAGE=$probe_image sh "$launcher" "$job" -- true >"$out" 2>"$err"
  rc=$?
fi
check 'contract label mismatch gives 3' [ "$rc" = 3 ]

# 14. A signal to the launcher removes its container within 5 seconds.
# A background job of a script starts with SIGINT ignored and cannot trap it,
# so the SIGINT row needs job control (its own process group). dash enables
# job control only with a terminal; without one the row is skipped visibly.
for sig in TERM INT HUP; do
  if [ "$sig" = INT ]; then
    set -m 2>/dev/null
    case $- in
      *m*) ;;
      *)
        skip 'SIGINT row: this shell cannot enable job control here (no terminal)'
        continue
        ;;
    esac
  fi
  sh "$launcher" "$job" -- sleep 60 >/dev/null 2>"$err" &
  pid=$!
  set +m
  i=0
  while no_container "$pid" && kill -0 "$pid" 2>/dev/null && [ "$i" -lt 30 ]; do
    sleep 1
    i=$((i + 1))
  done
  rc=started
  no_container "$pid" && rc=never-started
  kill -"$sig" "$pid" 2>/dev/null
  i=0
  while ! no_container "$pid" && [ "$i" -lt 5 ]; do
    sleep 1
    i=$((i + 1))
  done
  signal_ok() { [ "$rc" = started ] && no_container "$pid"; }
  check "SIG$sig removes the container within 5s" signal_ok
  wait "$pid"
done

if [ "$failures" -gt 0 ]; then
  printf '%s check(s) failed\n' "$failures"
  exit 1
fi
printf 'all checks passed\n'
