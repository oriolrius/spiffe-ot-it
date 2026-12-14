# Helpers for the Kubernetes part. Same output style as poc/steps/lib.sh.
K8S=$(cd "$(dirname "$0")/.." && pwd); ROOT=$(cd "$K8S/.." && pwd)
NODE=spiffe-k0s; FAILS=${FAILS:-0}
export KUBECONFIG=$K8S/.kubeconfig
title() { printf '\n\033[1;36m━━ %s\033[0m\n' "$*"; }
say()   { printf '\033[0;90m# %s\033[0m\n' "$*"; }
run()   { printf '\033[1;33m$\033[0m %s\n' "$*" >&2; "$@"; }
k()     { printf '\033[1;33m$\033[0m kubectl %s\n' "$*" >&2; kubectl "$@"; }
kq()    { kubectl "$@"; }                       # quiet (for checks)
srv()   { printf '\033[1;33m$\033[0m spire-server %s\n' "$*" >&2; kubectl -n spire-mgmt exec spire-server-0 -c spire-server -- /opt/spire/bin/spire-server "$@"; }
_check() { local want=$1 label=$2; shift 2; if "$@"; then got=ok; else got=fail; fi
  if [ "$got" = "$want" ]; then printf '  \033[1;32m✅ %s\033[0m\n' "$label"
  else printf '  \033[1;31m❌ %s (expected %s, got %s)\033[0m\n' "$label" "$want" "$got"; FAILS=$((FAILS+1)); fi; }
expect_ok()   { _check ok "$@"; }
expect_fail() { _check fail "$@"; }
wait_cmd() { local t=$1; shift; local i=0; while [ $i -lt "$t" ]; do "$@" >/dev/null 2>&1 && return 0; sleep 3; i=$((i+3)); done; return 1; }
entries() { kubectl -n spire-mgmt exec spire-server-0 -c spire-server -- /opt/spire/bin/spire-server entry count 2>/dev/null | grep -o '[0-9]*' | head -1; }
dentries() { kubectl -n spire-mgmt exec spire-server-0 -c spire-server -- /opt/spire/bin/spire-server entry show 2>/dev/null | grep -c "spiffe://fabrica.example/cpd/ns/dades/sa/$1\$"; }
finish() { [ "$FAILS" -eq 0 ] && printf '\n\033[1;32mstep OK\033[0m\n' || printf '\n\033[1;31m%s check(s) failed\033[0m\n' "$FAILS"; exit "$FAILS"; }
export -f dentries entries
