#!/bin/bash
# TTL 2m from the ClusterSPIFFEID: rotation without touching anything.
. "$(dirname "$0")/lib.sh"
title "k06 · Rotation (ttl 2m in the ClusterSPIFFEID)"
s1=$(kq -n dades exec deploy/dashboard -c app -- openssl x509 -in /run/svid/svid.pem -noout -serial); echo "    $s1"
expect_ok "dashboard SVID rotated" wait_cmd 150 sh -c "[ \"\$(kubectl -n dades exec deploy/dashboard -c app -- openssl x509 -in /run/svid/svid.pem -noout -serial)\" != \"$s1\" ]"
kq -n dades exec deploy/dashboard -c app -- openssl x509 -in /run/svid/svid.pem -noout -serial -enddate
expect_ok "data still flows after rotation" k -n dades exec deploy/dashboard -c app -- sh -c 'python3 /apps/mqtt_probe.py --host broker --mode mtls --certdir /run/svid --sub cpd/#'
finish
