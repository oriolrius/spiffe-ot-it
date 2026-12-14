#!/bin/bash
# Same security checks as the plant PoC, now in the cluster.
. "$(dirname "$0")/lib.sh"
title "k04 · mTLS, authorization, and a pod outside the policy"
P='python3 /apps/mqtt_probe.py --host broker --mode mtls --certdir /run/svid'
expect_ok   "dashboard receives ingest data over mTLS" k -n dades exec deploy/dashboard -c app -- sh -c "$P --sub cpd/#"
expect_ok   "dashboard (read-only) cannot publish: PUBACK Not authorized" bash -c "out=\$(kubectl -n dades exec deploy/dashboard -c app -- sh -c '$P --pub cpd/linia3/kpi fake'); echo \"\$out\"; grep -q 'Not authorized' <<< \"\$out\""
say "intrus runs the same image and the same sidecar, but its namespace is not selected by the ClusterSPIFFEID:"
sleep 20
expect_fail "intrus (namespace altres) gets no SVID" k -n altres exec deploy/intrus -c app -- test -s /run/svid/svid.pem
k -n altres logs deploy/intrus -c spiffe-helper --tail 2
finish
