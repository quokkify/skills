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

scratch=$(mktemp -d "${TMPDIR:-/tmp}/office-contract.XXXXXX") || exit 1
scratch=$(cd -P -- "$scratch" && pwd -P) || exit 1
cleanup() {
  docker rmi -f "$probe_image" >/dev/null 2>&1
  rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

job=$scratch/job
out=$scratch/out
err=$scratch/err
mkdir "$job" || exit 1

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

# 8. Unsafe or invalid job directories are refused before docker is touched.
ln -s "$job" "$scratch/link"
mkdir "$scratch/a,b"
for bad in / "$HOME" "$HOME/." "$(dirname -- "$HOME")" "$scratch/link" \
  "$scratch/missing" "$scratch/a,b"; do
  launch_nodocker "$bad" -- true
  check "JOBDIR '$bad' is refused with 2" [ "$rc" = 2 ]
done

# 9. The separator is mandatory.
launch_nodocker "$job" true
check 'missing -- is refused with 2' [ "$rc" = 2 ]

# 10. Spaces and non-ASCII characters in JOBDIR work.
odd=$scratch/'job с пробелом'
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

# 14. SIGTERM to the launcher removes its container within 5 seconds.
sh "$launcher" "$job" -- sleep 60 >/dev/null 2>"$err" &
pid=$!
i=0
while no_container "$pid" && kill -0 "$pid" 2>/dev/null && [ "$i" -lt 30 ]; do
  sleep 1
  i=$((i + 1))
done
rc=started
no_container "$pid" && rc=never-started
kill -TERM "$pid" 2>/dev/null
i=0
while ! no_container "$pid" && [ "$i" -lt 5 ]; do
  sleep 1
  i=$((i + 1))
done
term_ok() { [ "$rc" = started ] && no_container "$pid"; }
check 'SIGTERM removes the container within 5s' term_ok
wait "$pid"

if [ "$failures" -gt 0 ]; then
  printf '%s check(s) failed\n' "$failures"
  exit 1
fi
printf 'all checks passed\n'
