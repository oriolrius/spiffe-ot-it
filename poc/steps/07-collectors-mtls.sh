#!/bin/bash
# Gateways switch to SVIDs. No password anywhere. The historian in IT reads the data with its own SVID.
. "$(dirname "$0")/lib.sh"
title "07 · Collectors and historian with SVIDs"
helper() { # host user dir
  on "$1" -- "mkdir -p $3 && chown $2 $3 && chmod 700 $3 && sed 's#__AGENT__#agent#;s#__DIR__#$3#;s#__CMD__##' /conf/helper.conf.tmpl > /etc/spiffe-helper-$2.conf"
  bg "$1" "$2" "/tmp/helper-$2.log" "spiffe-helper -config /etc/spiffe-helper-$2.conf"
  expect_ok "$1: SVID files for $2" wait_for 30 "test -s $3/svid.pem" "$1"
}
on gateway-l3 -- 'pkill -f "collector.py --line linia3 --mode password"; rm -f /etc/collector.env; echo legacy collector stopped, password file deleted'
helper gateway-l3 collector /run/svid/collector
bg gateway-l3 collector /tmp/collector.log 'python3 /apps/collector.py --line linia3 --mode mtls --certdir /run/svid/collector'
helper gateway-l4 collector /run/svid/collector
bg gateway-l4 collector /tmp/collector.log 'python3 /apps/collector.py --line linia4 --mode mtls --certdir /run/svid/collector'
helper historian historian /run/svid/historian
sleep 8
on gateway-l3 -- 'tail -3 /tmp/collector.log'
on gateway-l3 -- '/apps/svid_info.sh /run/svid/collector/svid.pem'
say "Line 3 SVID chain = leaf + plant intermediate CA. Line 4 SVID = leaf signed by the central CA."
on gateway-l4 -- '/apps/svid_info.sh /run/svid/collector/svid.pem'
expect_ok "historian (IT) receives line 3 data over mTLS" on historian historian -- 'python3 /apps/mqtt_probe.py --mode mtls --certdir /run/svid/historian --sub fabrica/martorell/linia3/telemetry'
expect_ok "historian (IT) receives line 4 data over mTLS" on historian historian -- 'python3 /apps/mqtt_probe.py --mode mtls --certdir /run/svid/historian --sub fabrica/martorell/linia4/telemetry'
finish
