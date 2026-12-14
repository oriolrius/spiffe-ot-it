# Shared helpers for the step scripts. Every command is printed before it runs.
POC=$(cd "$(dirname "$0")/.." && pwd)
TD=fabrica.example
FAILS=${FAILS:-0}
dc() { docker compose -f "$POC/compose.yml" "$@"; }
title() { printf '\n\033[1;36m━━ %s\033[0m\n' "$*"; }
say()   { printf '\033[0;90m# %s\033[0m\n' "$*"; }
# on HOST [USER] -- 'shell command'   (runs inside the container that plays that host)
on() {
  local h=$1 u=root; shift; [ "$1" != "--" ] && { u=$1; shift; }; shift
  printf '\033[1;33m[%s as %s]$\033[0m %s\n' "$h" "$u" "$*" >&2
  dc exec -T -u "$u" "$h" sh -c "$*"
}
# bg HOST USER LOG 'command'  (start a daemon inside the container, output to LOG)
bg() {
  local h=$1 u=$2 log=$3; shift 3
  printf '\033[1;33m[%s as %s]$\033[0m %s  &> %s\n' "$h" "$u" "$*" "$log" >&2
  dc exec -d -u "$u" "$h" sh -c "exec $* >$log 2>&1"
}
_check() { # want(ok|fail) label cmd...
  local want=$1 label=$2; shift 2
  if "$@"; then got=ok; else got=fail; fi
  if [ "$got" = "$want" ]; then printf '  \033[1;32m✅ %s\033[0m\n' "$label"
  else printf '  \033[1;31m❌ %s (expected %s, got %s)\033[0m\n' "$label" "$want" "$got"; FAILS=$((FAILS+1)); fi
}
expect_ok()   { _check ok "$@"; }
expect_fail() { _check fail "$@"; }
# wait_for SECONDS 'shell test on host' HOST
wait_for() { local t=$1 test=$2 h=$3 i=0; while [ $i -lt "$t" ]; do dc exec -T "$h" sh -c "$test" >/dev/null 2>&1 && return 0; sleep 2; i=$((i+2)); done; return 1; }
finish() { [ "$FAILS" -eq 0 ] && printf '\n\033[1;32mstep OK\033[0m\n' || printf '\n\033[1;31m%s check(s) failed\033[0m\n' "$FAILS"; exit "$FAILS"; }
