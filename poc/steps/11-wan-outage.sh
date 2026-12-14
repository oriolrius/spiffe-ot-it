#!/bin/bash
# The plant loses its link to the data centre. Line 3 (plant SPIRE server) vs line 4 (central only).
. "$(dirname "$0")/lib.sh"
title "11 · WAN outage: plant cut from the data centre"
OUT=${OUT:-200}
before=$(on gateway-l3 -- "openssl x509 -in /run/svid/collector/svid.pem -noout -serial")
for h in spire-plant broker gateway-l4; do say "docker network disconnect wan $h"; docker network disconnect spiffe-ot-it_wan "spiffe-ot-it-$h-1"; done
say "Outage for $OUT s (> line 4 SVID TTL of 120 s)"
sleep "$OUT"
on gateway-l3 -- 'tail -2 /tmp/collector.log'
on gateway-l4 -- 'tail -2 /tmp/collector.log'
expect_ok "line 3 still rotates during the outage (plant server signs locally)" on gateway-l3 -- "[ \"\$(openssl x509 -in /run/svid/collector/svid.pem -noout -serial)\" != \"$before\" ] && openssl x509 -in /run/svid/collector/svid.pem -noout -checkend 30"
expect_ok "line 3 still publishes" on gateway-l3 -- 'tail -1 /tmp/collector.log | grep -q published'
expect_ok "line 4 SVID has expired (its SPIRE server is in the data centre)" on gateway-l4 -- '! openssl x509 -in /run/svid/collector/svid.pem -noout -checkend 0'
expect_ok "line 4 collector cannot publish any more" on gateway-l4 -- 'tail -1 /tmp/collector.log | grep -q ERROR'
on spire-plant -- 'spire-server localauthority x509 show 2>/dev/null | head -12'
say "The plant autonomy is bounded by its intermediate CA lifetime (ca_ttl 12h here)"
for h in spire-plant broker gateway-l4; do say "docker network connect wan $h"; docker network connect spiffe-ot-it_wan "spiffe-ot-it-$h-1"; done
expect_ok "line 4 recovers on its own when the link is back" wait_for 120 'tail -1 /tmp/collector.log | grep -q published' gateway-l4
finish
