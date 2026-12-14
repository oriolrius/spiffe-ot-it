#!/bin/bash
# THE PROBLEM: a static shared secret. Whoever has it IS the gateway, forever.
. "$(dirname "$0")/lib.sh"
title "01 · Before SPIFFE: static password in a file on the gateway"
on gateway-l3 -- 'printf "MQTT_USER=gateway\nMQTT_PASSWORD=Planta2019\n" > /etc/collector.env && chmod 644 /etc/collector.env && cat /etc/collector.env'
bg gateway-l3 collector /tmp/collector-legacy.log 'python3 /apps/collector.py --line linia3 --mode password --user gateway --password Planta2019'
sleep 6
on gateway-l3 -- 'tail -2 /tmp/collector-legacy.log'
say "The same password was copied to 20 gateways, a wiki page and a laptop. The attacker has it:"
expect_ok "ATTACK WORKS: attacker reads line 3 data with the stolen password" \
  on attacker -- 'python3 /apps/mqtt_probe.py --mode password --user gateway --password Planta2019 --sub "fabrica/martorell/#"'
expect_ok "ATTACK WORKS: attacker injects a fake temperature for line 3" \
  on attacker -- 'python3 /apps/mqtt_probe.py --mode password --user gateway --password Planta2019 --pub fabrica/martorell/linia3/telemetry "{\"Temperature\": 999}"'
say "Nothing expires. Nothing says WHICH gateway sent a message. Rotating the password = touching every gateway."
finish
