#!/bin/bash
# Scaling and cleanup of identities follow the pods automatically.
. "$(dirname "$0")/lib.sh"
title "k05 · Scale ingest 1 -> 5 -> 1"
k -n dades scale deploy/ingest --replicas 5
expect_ok "5 ingest pods Ready" wait_cmd 180 sh -c '[ $(kubectl -n dades get pods -l app=ingest --no-headers | grep -c "2/2 *Running") -eq 5 ]'
expect_ok "5 ingest entries created automatically" wait_cmd 60 bash -c "[ \$(dentries ingest) -eq 5 ]"
expect_ok "all 5 replicas have an SVID" wait_cmd 60 sh -c 'for p in $(kubectl -n dades get pods -l app=ingest -o name); do kubectl -n dades exec $p -c app -- test -s /run/svid/svid.pem || exit 1; done'
k -n dades scale deploy/ingest --replicas 1
expect_ok "entries of removed pods deleted automatically" wait_cmd 120 bash -c "[ \$(dentries ingest) -eq 1 ]"
finish
