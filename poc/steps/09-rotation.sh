#!/bin/bash
# SVIDs rotate on their own (at half of the TTL). Nobody touches anything.
. "$(dirname "$0")/lib.sh"
title "09 · Automatic rotation"
s1=$(on gateway-l3 -- "openssl x509 -in /run/svid/collector/svid.pem -noout -serial")
b1=$(on broker -- "openssl x509 -in /run/svid/svid.pem -noout -serial")
echo "    collector $s1 / broker $b1   (collector TTL 120 s, broker TTL 300 s)"
say "Waiting for the rotation of both (max ~3 min)..."
expect_ok "collector SVID rotated" wait_for 150 "[ \"\$(openssl x509 -in /run/svid/collector/svid.pem -noout -serial)\" != \"$s1\" ]" gateway-l3
expect_ok "broker SVID rotated" wait_for 200 "[ \"\$(openssl x509 -in /run/svid/svid.pem -noout -serial)\" != \"$b1\" ]" broker
sleep 4
say "Does mosquitto serve the NEW certificate after spiffe-helper sent SIGHUP?"
b2=$(on broker -- "openssl x509 -in /run/svid/svid.pem -noout -serial")
served=$(on historian historian -- "openssl s_client -connect broker:8883 -cert /run/svid/historian/svid.pem -key /run/svid/historian/svid_key.pem -CAfile /run/svid/historian/bundle.pem </dev/null 2>/dev/null | openssl x509 -noout -serial")
echo "    on disk: $b2   served: $served"
expect_ok "broker serves the rotated certificate" [ "$b2" = "$served" ]
on gateway-l3 -- 'grep "my SVID" /tmp/collector.log | tail -3'
expect_ok "data still flows after rotation" on historian historian -- 'python3 /apps/mqtt_probe.py --mode mtls --certdir /run/svid/historian --sub fabrica/martorell/linia3/telemetry'
finish
