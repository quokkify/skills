#!/bin/sh
# Contract test for office-run and office-extend: runs the real scripts against
# the real docker daemon and checks behaviour, never the text of the docker
# flags. The office-extend rows build images and need network for the build.
# Usage: OFFICE_SANDBOX_IMAGE=<image> [OFFICE_CONTRACT_SH=<shell>] <shell> tests/contract.sh
# The image defaults to the launcher's own default. OFFICE_CONTRACT_SH is the
# shell that runs the scripts under test (default sh); set it to the shell
# that runs this test so both are exercised by the same interpreter. Exit
# status: 0 when every check passes, 1 otherwise.
# -ef compares directories by identity; dash, bash, busybox and BSD test all support it.
# shellcheck disable=SC3013
set -u

shell=${OFFICE_CONTRACT_SH:-sh}
here=$(cd -P -- "$(dirname -- "$0")" && pwd -P) || exit 1
launcher=$here/../scripts/office-run
extender=$here/../scripts/office-extend
image=${OFFICE_SANDBOX_IMAGE:-ghcr.io/quokkify/office-sandbox:office}
label=org.quokkify.office-sandbox.contract
probe_image=office-run-contract-probe:$$
failures=0
nl='
'

# The scratch area sits under $HOME so that a jobs directory wrongly accepted
# as $HOME (or a parent of it) would let a run through, and the rows that
# forbid it can tell the difference. Its name does not start with a dot: a
# jobs directory inside a dot-directory of the home directory is refused.
# Traps go in first; cleanup removes only a directory that mktemp created
# with the expected prefix, and may run more than once.
tmp=
dot=
nosock=
# office-extend test images are named ct-<pid>-<n>, unique to this run;
# remove_local_tags removes those and their temporary tags, nothing else.
t=ct-$$-
local_tags() {
  docker image ls --format '{{.Repository}}:{{.Tag}}' office-sandbox-local |
    grep "^office-sandbox-local:$t" | sort
}
remove_local_tags() {
  local_tags | while read -r ref; do
    docker rmi "$ref" >/dev/null 2>&1
  done
}
cleanup() {
  docker rmi -f "$probe_image" >/dev/null 2>&1
  remove_local_tags
  case $tmp in
    "$HOME"/office-contract.?*) rm -rf -- "$tmp" ;;
  esac
  tmp=
  case $dot in
    "$HOME"/.office-contract-dot.?*) rm -rf -- "$dot" ;;
  esac
  dot=
  case $nosock in
    */office-contract-nosock.?*) rm -rf -- "$nosock" ;;
  esac
  nosock=
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
tmp=$(mktemp -d "$HOME/office-contract.XXXXXX") || exit 1
scratch=$(cd -P -- "$tmp" && /bin/pwd -P) || exit 1

jobs=$scratch/jobs
OFFICE_JOBS_DIR=$jobs
export OFFICE_JOBS_DIR
job=$jobs/job
outside=$scratch/outside
out=$scratch/out
err=$scratch/err
mkdir "$jobs" "$job" "$outside" || exit 1
# An unreachable daemon: a socket path whose directory exists but holds no
# socket. The scripts accept it, and docker then fails to connect, so 125
# means validation passed and docker was reached. The directory lies outside
# HOME, so it is not inside any jobs directory a row forbids (HOME, a parent
# of it, a dot-directory of it): only the rule a row tests can refuse it.
nosock=$(mktemp -d "${TMPDIR:-/tmp}/office-contract-nosock.XXXXXX") || exit 1
p=$(cd -P -- "$nosock" && /bin/pwd -P) || exit 1
nosock=$p
home_phys=$(cd -P -- "$HOME" && /bin/pwd -P) || exit 1
case $nosock/ in
  "$home_phys"/*)
    rmdir -- "$nosock"
    nosock=$(mktemp -d /tmp/office-contract-nosock.XXXXXX) || exit 1
    p=$(cd -P -- "$nosock" && /bin/pwd -P) || exit 1
    nosock=$p
    ;;
esac
bad_host=unix://$nosock/docker.sock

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
  "$shell" "$launcher" "$@" >"$out" 2>"$err" &
  pid=$!
  wait "$pid"
  rc=$?
}
# launch_nodocker ARGS...: the same with an unreachable docker daemon, so
# any attempt to start a container fails with 125 instead of running.
launch_nodocker() {
  DOCKER_HOST=$bad_host "$shell" "$launcher" "$@" >"$out" 2>"$err"
  rc=$?
}
# env_nodocker VAR=VALUE... "$shell" "$launcher" ARGS...: the same through env(1),
# for rows that change other variables (HOME, OFFICE_JOBS_DIR).
env_nodocker() {
  env DOCKER_HOST="$bad_host" "$@" >"$out" 2>"$err"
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
mkdir -p "$jobs/a,b" "$outside/sub" "$jobs/a/b"
ln -s "$outside" "$job/escape"
for bad in / "$HOME" "$HOME/." "$(dirname -- "$HOME")" "$jobs/link" \
  "$jobs/missing" "$jobs/a,b" "$jobs" "$jobs/." "$outside" "$job/escape/sub" \
  "$jobs/a/b"; do
  launch_nodocker "$bad" -- true
  check "JOBDIR '$bad' is refused with 2" [ "$rc" = 2 ]
done
# Each forbidden jobs directory is paired with one of its direct children,
# so only the jobs-directory rule can refuse the run.
top=/$(printf '%s' "$scratch" | cut -d/ -f2)
for pair in "$HOME|$scratch" "/|$top" "$(dirname -- "$HOME")|$HOME"; do
  root=${pair%%|*}
  env_nodocker OFFICE_JOBS_DIR="$root" "$shell" "$launcher" "${pair#*|}" -- true
  check "OFFICE_JOBS_DIR '$root' is refused with 2" [ "$rc" = 2 ]
done

# 8a. A wrong HOME fails closed. When the account database names a home,
# HOME must be that directory (/tmp is outside the real home, so only the
# account-database rule refuses these rows). The lookup uses the same tools,
# by the same absolute paths, as the scripts.
env_nodocker HOME=/nonexistent "$shell" "$launcher" "$job" -- true
check 'HOME=/nonexistent is refused with 2' [ "$rc" = 2 ]
acct=
for tool in /usr/bin/getent /bin/getent; do
  if [ -x "$tool" ]; then
    acct=$("$tool" passwd "$(/usr/bin/id -u)" 2>/dev/null | cut -d: -f6)
    break
  fi
done
if [ -z "$acct" ] && [ -x /usr/bin/dscl ]; then
  acct=$(/usr/bin/dscl . -read "/Users/$(/usr/bin/id -un)" NFSHomeDirectory 2>/dev/null | sed -n 's/^NFSHomeDirectory: *//p')
fi
has_acct() { [ -n "$acct" ] && [ "$acct" -ef "$HOME" ]; }
if has_acct; then
  env_nodocker HOME=/tmp OFFICE_JOBS_DIR="$HOME" "$shell" "$launcher" "$scratch" -- true
  check 'unrelated HOME, jobs directory = real home: refused with 2' [ "$rc" = 2 ]
  env_nodocker HOME=/tmp OFFICE_JOBS_DIR="$(dirname -- "$HOME")" "$shell" "$launcher" "$HOME" -- true
  check 'unrelated HOME, jobs directory = parent of real home: refused with 2' [ "$rc" = 2 ]
else
  skip 'account-database rows: no getent/dscl home matching HOME here'
fi

# 8d. The docker CLI runs plugins from $HOME/.docker, so a caller-chosen HOME
# must not decide what runs as "docker build". A scratch HOME holds a planted
# docker-buildx plugin that leaves a marker (the reviewer's experiment); the
# rows run with docker reachable, so only the HOME rule can refuse them.
fakehome=$scratch/fakehome
marker=$scratch/plugin-ran
mkdir -p "$fakehome/.docker/cli-plugins" || exit 1
printf '#!/bin/sh\n: >"%s"\nexit 1\n' "$marker" >"$fakehome/.docker/cli-plugins/docker-buildx"
chmod 755 "$fakehome/.docker/cli-plugins/docker-buildx"
planted_ok() { [ "$rc" = 2 ] && [ ! -e "$marker" ]; }
if has_acct; then
  HOME=$fakehome "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
  rc=$?
  check 'office-run: HOME with a planted docker plugin is refused with 2' planted_ok
  HOME=$fakehome OFFICE_SANDBOX_IMAGE=$image "$shell" "$extender" "${t}h" apt:no-such-package-xyz >"$out" 2>"$err"
  rc=$?
  check 'office-extend: HOME with a planted docker plugin is refused with 2, plugin not run' planted_ok
else
  skip 'planted-plugin HOME rows: no getent/dscl home matching HOME here'
fi
# HOME inside the jobs directory (a job directory) is refused in every case.
env_nodocker HOME="$job" "$shell" "$launcher" "$job" -- true
check 'office-run: HOME = a job directory is refused with 2' [ "$rc" = 2 ]
env_nodocker HOME="$job" "$shell" "$extender" "${t}h" apt:file
check 'office-extend: HOME = a job directory is refused with 2' [ "$rc" = 2 ]
# 8e. The docker CLI's environment and PATH are cleaned before the first
# external command (same rules in both scripts; the office-extend rows are
# in 15a). plant FILE MARKER writes a script that only leaves MARKER.
plant() {
  printf '#!/bin/sh\n: >"%s"\nexit 0\n' "$2" >"$1" && chmod 755 "$1"
}
# DOCKER_CONFIG names a directory with a planted plugin and a context that
# does not exist: if honoured, office-run would fail with 125 (or run it).
dcrun=$scratch/dockerconfig-run
mkdir -p "$dcrun/cli-plugins" || exit 1
plant "$dcrun/cli-plugins/docker-buildx" "$scratch/dc-ran"
printf '{"currentContext": "office-contract-none"}\n' >"$dcrun/config.json"
DOCKER_CONFIG=$dcrun "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
rc=$?
dcrun_ok() { [ "$rc" = 0 ] && [ ! -e "$scratch/dc-ran" ]; }
check 'office-run: DOCKER_CONFIG is ignored (run works, planted plugin not run)' dcrun_ok
for h in ssh://example.invalid tcp://192.0.2.1:2375; do
  DOCKER_HOST=$h "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
  rc=$?
  check "office-run: DOCKER_HOST=$h is refused with 2" [ "$rc" = 2 ]
  DOCKER_HOST=$h "$shell" "$extender" "${t}h" apt:file >"$out" 2>"$err"
  rc=$?
  check "office-extend: DOCKER_HOST=$h is refused with 2" [ "$rc" = 2 ]
done
# A unix socket inside a job directory could be served by the job itself,
# also through a link outside that points into the jobs directory. The
# socket's directory must exist.
ln -s "$job" "$outside/tojob"
ln -s "$jobs" "$outside/tojobs"
for h in "unix://$job/docker.sock" "unix://$jobs/docker.sock" \
  "unix://$outside/tojob/d.sock" "unix://$outside/tojobs/d.sock" \
  unix:///nonexistent/x.sock unix:// "unix://$outside/" unix:/// \
  "unix://$outside/sub/.." "unix://$outside/sub/."; do
  DOCKER_HOST=$h "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
  rc=$?
  check "office-run: DOCKER_HOST=$h is refused with 2" [ "$rc" = 2 ]
  DOCKER_HOST=$h "$shell" "$extender" "${t}h" apt:file >"$out" 2>"$err"
  rc=$?
  check "office-extend: DOCKER_HOST=$h is refused with 2" [ "$rc" = 2 ]
done
# A fake docker in a job directory first on PATH, and one in the current
# directory with "." first on PATH: neither runs, the real docker does.
pathjob=$jobs/pathjob
cwdfake=$scratch/cwdfake
mkdir "$pathjob" "$cwdfake" || exit 1
plant "$pathjob/docker" "$scratch/fake-ran"
plant "$cwdfake/docker" "$scratch/fake-ran"
fake_ok() { [ "$rc" = 0 ] && [ ! -e "$scratch/fake-ran" ]; }
PATH=$pathjob:$PATH "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
rc=$?
check 'office-run: fake docker in a job directory on PATH is not run' fake_ok
(cd "$cwdfake" && PATH=.:$PATH exec "$shell" "$launcher" "$job" -- true) >"$out" 2>"$err"
rc=$?
check 'office-run: fake docker in . on PATH is not run' fake_ok
# A PATH entry that is a symbolic link inside a job directory, pointing
# outside the jobs directory, is kept only in its resolved form: a job could
# swap the link between the check and the use. The docker behind the link
# leaves a marker only when it is reached through the in-job spelling, then
# runs the real docker.
real_docker=$(command -v docker)
linkjob=$jobs/linkjob
mkdir "$linkjob" "$outside/bin" || exit 1
ln -s "$outside/bin" "$linkjob/bin"
# shellcheck disable=SC2016 # $0 and $@ are expanded by the planted docker
printf '#!/bin/sh\ncase $0 in "%s"/*) : >"%s" ;; esac\nexec "%s" "$@"\n' \
  "$linkjob/bin" "$scratch/link-ran" "$real_docker" >"$outside/bin/docker"
chmod 755 "$outside/bin/docker"
link_ok() { [ "$rc" = 0 ] && [ ! -e "$scratch/link-ran" ]; }
PATH=$linkjob/bin:$PATH "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
rc=$?
check 'office-run: PATH entry linked from a job directory is used only resolved' link_ok
# A PATH entry whose resolved form contains ":" is dropped: kept, it would
# split into a relative entry that finds a fake docker in the current
# directory.
mkdir "$outside/q:colonbin" "$cwdfake/colonbin" || exit 1
ln -s "$outside/q:colonbin" "$outside/colonlink"
plant "$cwdfake/colonbin/docker" "$scratch/colon-ran"
(cd "$cwdfake" && PATH=$outside/colonlink:$PATH exec "$shell" "$launcher" "$job" -- true) >"$out" 2>"$err"
rc=$?
colon_ok() { [ "$rc" = 0 ] && [ ! -e "$scratch/colon-ran" ]; }
check 'office-run: PATH entry resolving to a name with ":" is dropped' colon_ok

# 8f. A jobs directory that is, or lies inside, a dot-directory of the home
# directory (or ~/Library) is refused: with jobs in ~/.docker, a job named
# cli-plugins would let contained code plant a docker plugin. Docker is
# reachable in the first row, so only this rule refuses it, and the file the
# command would write never appears.
dot=$(mktemp -d "$HOME/.office-contract-dot.XXXXXX") || exit 1
mkdir "$dot/cli-plugins" "$dot/inner" "$dot/inner/job" || exit 1
OFFICE_JOBS_DIR=$dot "$shell" "$launcher" "$dot/cli-plugins" -- touch /data/docker-buildx >"$out" 2>"$err"
rc=$?
dot_ok() { [ "$rc" = 2 ] && [ ! -e "$dot/cli-plugins/docker-buildx" ]; }
check 'office-run: jobs directory = a dot-directory of HOME is refused with 2, nothing planted' dot_ok
env_nodocker OFFICE_JOBS_DIR="$dot/inner" "$shell" "$launcher" "$dot/inner/job" -- true
check 'office-run: jobs directory inside a dot-directory of HOME is refused with 2' [ "$rc" = 2 ]
env_nodocker OFFICE_JOBS_DIR="$dot" "$shell" "$extender" "${t}h" apt:file
check 'office-extend: jobs directory = a dot-directory of HOME is refused with 2' [ "$rc" = 2 ]
library_child=$HOME/Library/Caches
if [ -d "$library_child" ]; then
  env_nodocker OFFICE_JOBS_DIR="$HOME/Library" "$shell" "$launcher" "$library_child" -- true
  check 'office-run: jobs directory = HOME/Library is refused with 2' [ "$rc" = 2 ]
else
  skip "Library row: $library_child does not exist here"
fi

# Both scripts carry the same shared block of these rules.
shared() { sed -n '/^# BEGIN shared rules/,/^# END shared rules/p' "$1"; }
shared_ok() { [ -n "$(shared "$launcher")" ] && [ "$(shared "$launcher")" = "$(shared "$extender")" ]; }
rc=-
check 'office-run and office-extend carry the same shared HOME block' shared_ok

# 8b. Case variants name the same directory on a case-insensitive filesystem.
home_up=$(upper "$HOME")
if [ "$home_up" != "$HOME" ] && [ -d "$home_up" ] && [ "$home_up" -ef "$HOME" ]; then
  parent_up=$(upper "$(dirname -- "$HOME")")
  for bad in "$home_up" "$parent_up"; do
    launch_nodocker "$bad" -- true
    check "case variant JOBDIR '$bad' is refused with 2" [ "$rc" = 2 ]
  done
  # JOBDIR spelled the same way, so only an identity check refuses it.
  env_nodocker OFFICE_JOBS_DIR="$home_up" "$shell" "$launcher" "$(upper "$scratch")" -- true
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
"$shell" "$launcher" --timeout 2 "$job" -- sleep 5 >/dev/null 2>"$err" &
p1=$!
"$shell" "$launcher" "$job" -- sleep 5 >/dev/null 2>"$scratch/err2" &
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
  OFFICE_SANDBOX_IMAGE=$probe_image "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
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
  "$shell" "$launcher" "$job" -- sleep 60 >/dev/null 2>"$err" &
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

# 15. office-extend builds office-sandbox-local:<NAME> from named packages
# only. Its scratch directories go to a private TMPDIR so leftovers show.
# Test images are named ${t}<n> ($t is unique to this run).
extend() {
  "$shell" "$extender" "$@" >"$out" 2>"$err"
  rc=$?
}
# extend_img IMAGE ARGS... and launch_img IMAGE ARGS...: the same with
# OFFICE_SANDBOX_IMAGE set for that one call (an assignment in front of a
# function call would stay set in a POSIX shell).
extend_img() {
  img=$1
  shift
  OFFICE_SANDBOX_IMAGE=$img "$shell" "$extender" "$@" >"$out" 2>"$err"
  rc=$?
}
launch_img() {
  img=$1
  shift
  OFFICE_SANDBOX_IMAGE=$img "$shell" "$launcher" "$@" >"$out" 2>"$err" &
  pid=$!
  wait "$pid"
  rc=$?
}
extend_nodocker() {
  DOCKER_HOST=$bad_host "$shell" "$extender" "$@" >"$out" 2>"$err"
  rc=$?
}
image_id() { docker image inspect --format '{{.Id}}' -- "$1" 2>/dev/null; }
# no_leftovers TAGS: no scratch directory remains and the test tags are TAGS.
no_leftovers() {
  for f in "$jobs"/office-extend.* "$tmpdir"/* "$tmpdir"/.[!.]*; do
    if [ -e "$f" ]; then return 1; fi
  done
  [ "$(local_tags)" = "$1" ]
}
tmpdir=$scratch/tmpdir
mkdir "$tmpdir" || exit 1
TMPDIR=$tmpdir
export TMPDIR
i1=office-sandbox-local:${t}1
i2=office-sandbox-local:${t}2
i12=$(printf '%s\n' "$i1" "$i2" | sort)

# 15a. Anything but a valid NAME, package SPECs and base image is refused
# before docker is touched (an unreachable daemon would give 125 instead).
# shellcheck disable=SC2016 # '$(id)' is meant literally
for bad in 'pip:tabulate' 'apt:file;id' 'apt:-o' 'pip:https://example.org/x.whl' \
  'curl:x' 'apt:' 'pip:==1' 'pip:a==' 'pip:a==1==2' 'pip:a==-1' 'apt:a b' \
  'apt:a/b' 'apt:a=1' 'pip:a==1;b' 'pip:a[x]==1' 'apt:$(id)' "apt:a${nl}RUN id"; do
  extend_nodocker "${t}3" "$bad"
  check "SPEC '$bad' is refused with 2" [ "$rc" = 2 ]
done
for bad in T1 ../x -x '' "$(printf '%042d' 0)"; do
  extend_nodocker "$bad" apt:file
  check "NAME '$bad' is refused with 2" [ "$rc" = 2 ]
done
extend_nodocker "${t}3"
check 'no SPEC is refused with 2' [ "$rc" = 2 ]
for bad in -x "x${nl}RUN id" 'x AS y' "office-sandbox-local:${t}3"; do
  env_nodocker OFFICE_SANDBOX_IMAGE="$bad" "$shell" "$extender" "${t}3" apt:file
  check "base image '$bad' is refused with 2" [ "$rc" = 2 ]
done
env_nodocker OFFICE_JOBS_DIR="$scratch/missing" "$shell" "$extender" "${t}3" apt:file
check 'missing jobs directory is refused with 2' [ "$rc" = 2 ]
# The jobs-directory rules of office-run apply before the build.
for root in / "$HOME" "$(dirname -- "$HOME")"; do
  env_nodocker OFFICE_JOBS_DIR="$root" "$shell" "$extender" "${t}3" apt:file
  check "office-extend: OFFICE_JOBS_DIR '$root' is refused with 2" [ "$rc" = 2 ]
done
# A copy of office-extend without office-run next to it.
mkdir "$scratch/lone" && cp "$extender" "$scratch/lone/office-extend"
env_nodocker "$shell" "$scratch/lone/office-extend" "${t}3" apt:file
check 'office-run missing next to office-extend is refused with 2' [ "$rc" = 2 ]
# A base that is absent locally is pulled only from the published
# repository. Docker is reachable here; a docker shim first on PATH logs
# every subcommand, so the row shows that no pull was attempted. The shim
# lives outside the jobs directory, so the PATH rule keeps it: a caller who
# can put a program on PATH outside the jobs directory already runs host
# commands, which the scripts do not defend against (see their threat model).
# The shim also logs the DOCKER_HOST value docker receives.
mkdir "$scratch/shim" || exit 1
# shellcheck disable=SC2016 # "$*", "$@" and $DOCKER_HOST are expanded by the shim
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s"\nprintf "%%s\\n" "${DOCKER_HOST-}" >>"%s"\nexec "%s" "$@"\n' \
  "$scratch/docker.log" "$scratch/host.log" "$real_docker" >"$scratch/shim/docker"
chmod 755 "$scratch/shim/docker"
PATH=$scratch/shim:$PATH OFFICE_SANDBOX_IMAGE=registry.example/x:1 "$shell" "$extender" "${t}3" apt:file >"$out" 2>"$err"
rc=$?
nopull_ok() {
  [ "$rc" = 2 ] && grep -q '^image inspect' "$scratch/docker.log" &&
    ! grep -q pull "$scratch/docker.log"
}
check 'absent base outside the published repository: 2, no pull attempted' nopull_ok
# office-run follows the same rule for its image.
: >"$scratch/docker.log"
PATH=$scratch/shim:$PATH OFFICE_SANDBOX_IMAGE=registry.example/x:1 "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
rc=$?
check 'office-run: absent image outside the published repository: 2, no pull attempted' nopull_ok
# A socket directory named "-" is a relative path, never cd's "previous
# directory" (dash's cd - would land in $OLDPWD, here the jobs directory, and
# print it). There is no ./- here, so the value is refused.
(cd -- "$outside" && OLDPWD=$jobs DOCKER_HOST=unix://-/d.sock exec "$shell" "$launcher" "$job" -- true) >"$out" 2>"$err"
rc=$?
check 'office-run: DOCKER_HOST=unix://-/d.sock with OLDPWD = jobs directory is refused with 2' [ "$rc" = 2 ]
(cd -- "$outside" && OLDPWD=$jobs DOCKER_HOST=unix://-/d.sock exec "$shell" "$extender" "${t}3" apt:file) >"$out" 2>"$err"
rc=$?
check 'office-extend: DOCKER_HOST=unix://-/d.sock with OLDPWD = jobs directory is refused with 2' [ "$rc" = 2 ]
(cd -- "$outside" && OLDPWD=$jobs DOCKER_HOST=$bad_host exec "$shell" "$launcher" - -- true) >"$out" 2>"$err"
rc=$?
check "JOBDIR '-' with OLDPWD = jobs directory is refused with 2" [ "$rc" = 2 ]
# The DOCKER_HOST rule of 8e, seen from docker through the shim's host.log.
# host_both NAME CHECK: run both scripts with DOCKER_HOST=$sockhost from the
# current directory, then CHECK each.
host_both() {
  for target in office-run office-extend; do
    : >"$scratch/host.log"
    if [ "$target" = office-run ]; then
      PATH=$scratch/shim:$PATH DOCKER_HOST=$sockhost "$shell" "$launcher" "$job" -- true >"$out" 2>"$err"
    else
      PATH=$scratch/shim:$PATH DOCKER_HOST=$sockhost "$shell" "$extender" "${t}3" apt:file >"$out" 2>"$err"
    fi
    rc=$?
    check "$target: $1" "$2"
  done
}
# host_ok: accepted (docker reached, no daemon there) and every value docker
# received is exactly $want.
host_ok() { [ "$rc" = 125 ] && [ -s "$scratch/host.log" ] && ! grep -qvxF "$want" "$scratch/host.log"; }
host_refused_ok() { [ "$rc" = 2 ] && ! grep -qF "$jobs/" "$scratch/host.log"; }
# An existing outside directory, then "/." until the value is longer than
# 1024 bytes, then "/../jobs/job": it names a job directory once shortened.
# Where PATH_MAX is 1024 it is too long to resolve and the missing-directory
# rule refuses it; where PATH_MAX is larger it resolves into the job and the
# jobs-directory rule refuses it. Either way 2, and docker never sees it.
sockhost=$outside
while [ "${#sockhost}" -le 1024 ]; do sockhost=$sockhost/.; done
sockhost=unix://$sockhost/../jobs/job/d.sock
host_both 'over-long DOCKER_HOST naming a job directory is refused with 2' host_refused_ok
# A link outside the jobs directory to a directory outside it: accepted, and
# docker gets the resolved form.
ln -s "$nosock" "$scratch/socklink"
sockhost=unix://$scratch/socklink/d.sock
want=unix://$nosock/d.sock
host_both 'DOCKER_HOST through an outside link reaches docker resolved' host_ok
# A relative socket path is resolved against the current directory: accepted
# outside the jobs directory, refused inside a job.
back=$(/bin/pwd -P)
sockhost=unix://d.sock
cd -- "$nosock" || exit 1
host_both 'relative DOCKER_HOST outside the jobs directory reaches docker resolved' host_ok
cd -- "$job" || exit 1
host_both 'relative DOCKER_HOST from inside a job is refused with 2' host_refused_ok
cd -- "$back" || exit 1
# A local base without the contract label is refused before any build.
rc=build
if printf 'FROM %s\nLABEL %s=\n' "$image" "$label" |
  docker build -q -t "$probe_image" - >/dev/null 2>"$err"; then
  extend_img "$probe_image" "${t}3" apt:file
fi
check 'base without the contract label is refused with 2' [ "$rc" = 2 ]
# The PATH rule of 8e for office-extend, on the same unlabeled base: the
# real docker must report the missing label, and the fake must not run.
fakeext_ok() { [ "$rc" = 2 ] && grep -q 'does not carry' "$err" && [ ! -e "$scratch/fake-ran" ]; }
PATH=$pathjob:$PATH OFFICE_SANDBOX_IMAGE=$probe_image "$shell" "$extender" "${t}3" apt:file >"$out" 2>"$err"
rc=$?
check 'office-extend: fake docker in a job directory on PATH is not run' fakeext_ok
(cd "$cwdfake" && PATH=.:$PATH OFFICE_SANDBOX_IMAGE=$probe_image exec "$shell" "$extender" "${t}3" apt:file) >"$out" 2>"$err"
rc=$?
check 'office-extend: fake docker in . on PATH is not run' fakeext_ok
linkext_ok() { [ "$rc" = 2 ] && grep -q 'does not carry' "$err" && [ ! -e "$scratch/link-ran" ]; }
PATH=$linkjob/bin:$PATH OFFICE_SANDBOX_IMAGE=$probe_image "$shell" "$extender" "${t}3" apt:file >"$out" 2>"$err"
rc=$?
check 'office-extend: PATH entry linked from a job directory is used only resolved' linkext_ok
rc=-
check 'refused calls created no image' no_leftovers ''

# 15b. An apt package and a pinned pip package are added; the result runs
# under office-run (contract label inherited, so not 3), not as root. The
# first build runs through a symbolic link to office-extend, with a trailing
# slash on OFFICE_JOBS_DIR.
mkdir "$scratch/bin" && ln -s "$extender" "$scratch/bin/office-extend"
OFFICE_JOBS_DIR=$jobs/ "$shell" "$scratch/bin/office-extend" "${t}1" apt:file >"$out" 2>"$err"
rc=$?
ext_ok() { [ "$rc" = 0 ] && [ "$(cat "$out")" = "$i1" ]; }
check 'office-extend (via a symlink) NAME apt:file prints exactly the image' ext_ok
launch_img "$i1" "$job" -- file --version
check 'file --version runs in the apt:file image' [ "$rc" = 0 ]
launch_img "$i1" "$job" -- id -u
check 'the apt:file image does not run as root' uid_ok
extend "${t}2" pip:tabulate==0.9.0
check 'office-extend NAME pip:tabulate==0.9.0 exits 0' [ "$rc" = 0 ]
launch_img "$i2" "$job" -- python -c 'import tabulate'
check 'tabulate imports in the pip image' [ "$rc" = 0 ]
rc=-
check 'successful builds leave only their images' no_leftovers "$i12"

# 15c. A failed build gives 125 and leaves no image. An apt name is exact:
# apt-get alone would install every match of "cowsa." as a regular
# expression, read "jq+" as jq and "jq-" as a removal, and succeed. pip
# takes wheels only: docopt 0.6.2 exists only as a source distribution.
for bad in apt:no-such-package-xyz apt:cowsa. apt:jq+ apt:jq- pip:docopt==0.6.2; do
  extend "${t}4" "$bad"
  check "'$bad' gives 125" [ "$rc" = 125 ]
done
before=$(image_id "$i1")
extend "${t}1" apt:no-such-package-xyz
check 'failed rebuild gives 125' [ "$rc" = 125 ]
check 'failed rebuild leaves the existing image untouched' [ "$(image_id "$i1")" = "$before" ]

# 15d. A derived image that fails office-selftest gives 1 and is removed.
rc=build
if printf 'FROM %s\nUSER 0\nRUN rm /usr/local/bin/office-selftest\nUSER 65534:65534\n' "$image" |
  docker build -q -t "$probe_image" - >/dev/null 2>"$err"; then
  extend_img "$probe_image" "${t}1" apt:file
fi
check 'failed self-test gives 1' [ "$rc" = 1 ]
check 'failed self-test leaves the existing image untouched' [ "$(image_id "$i1")" = "$before" ]
# office-run's own exit code decides: 125 (could not run) stays 125, 3 (a
# contract mismatch) is a failed self-test. A stand-in office-run next to a
# copy of office-extend returns the code.
# shellcheck disable=SC2016 # $OFFICE_TEST_RC is expanded by the stand-in
mkdir "$scratch/fake" && cp "$extender" "$scratch/fake/office-extend" &&
  printf '#!/bin/sh\nexit "$OFFICE_TEST_RC"\n' >"$scratch/fake/office-run"
for pair in 125:125 3:1; do
  OFFICE_TEST_RC=${pair%:*} "$shell" "$scratch/fake/office-extend" "${t}1" apt:file >"$out" 2>"$err"
  rc=$?
  check "office-run exit ${pair%:*} during the self-test gives ${pair#*:}" [ "$rc" = "${pair#*:}" ]
done
rc=-
check 'failed builds leave nothing behind' no_leftovers "$i12"

# 15e. SIGTERM during the build removes the build context and the image.
# The base's apt-get hangs, and a per-run label defeats the build cache.
rc=build
if {
  printf 'FROM %s\nLABEL org.quokkify.office-sandbox.test=%s\nUSER 0\n' "$image" "$$"
  printf '%s\n' "RUN printf '#!/bin/sh\\nsleep 60\\n' >/usr/local/bin/apt-get && chmod 755 /usr/local/bin/apt-get"
} | docker build -q -t "$probe_image" - >/dev/null 2>"$err"; then
  OFFICE_SANDBOX_IMAGE=$probe_image "$shell" "$extender" "${t}5" apt:file >/dev/null 2>"$err" &
  pid=$!
  sleep 5
  kill -TERM "$pid" 2>/dev/null
  wait "$pid"
  rc=$?
fi
check 'SIGTERM during the build gives 143' [ "$rc" = 143 ]
rc=-
check 'SIGTERM during the build leaves nothing behind' no_leftovers "$i12"

# 15f. The reviewer's DOCKER_CONFIG experiment: a planted docker-buildx in
# DOCKER_CONFIG/cli-plugins would run during the build. A real (cached)
# apt:file build runs, so the row shows the plugin is not used even when the
# build happens; the image is removed below with the other test images.
dcbuild=$scratch/dockerconfig-build
mkdir -p "$dcbuild/cli-plugins" || exit 1
plant "$dcbuild/cli-plugins/docker-buildx" "$scratch/dc-ran"
DOCKER_CONFIG=$dcbuild OFFICE_SANDBOX_IMAGE=$image "$shell" "$extender" "${t}6" apt:file >"$out" 2>"$err"
rc=$?
check 'office-extend: DOCKER_CONFIG is ignored (build works, planted plugin not run)' dcrun_ok

remove_local_tags
check "this run's test images office-sandbox-local:$t* are removed" [ -z "$(local_tags)" ]

if [ "$failures" -gt 0 ]; then
  printf '%s check(s) failed\n' "$failures"
  exit 1
fi
printf 'all checks passed\n'
