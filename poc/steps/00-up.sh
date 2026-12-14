#!/bin/bash
# Start the "hosts". Only the PLC runs on its own. Broker starts in its legacy form (static password).
. "$(dirname "$0")/lib.sh"
title "00 · Start the plant and the data centre (nothing of SPIFFE yet)"
say "8 containers = 8 hosts; 4 networks: it, wan (plant<->data centre link), plant, ot"
dc up -d
say "Legacy broker: one shared user/password for every gateway, plain TCP 1883"
on broker -- 'mkdir -p /etc/mosquitto/listeners.d && cp /conf/listener-legacy.conf /etc/mosquitto/listeners.d/ \
  && mosquitto_passwd -c -b /etc/mosquitto/passwd gateway Planta2019 && chown mosquitto /etc/mosquitto/passwd'
bg broker root /var/log/mosquitto.log 'mosquitto -c /conf/mosquitto-base.conf'
expect_ok "PLC answers OPC UA on the ot network" wait_for 30 'nc -z plc 4840' gateway-l3
expect_ok "broker listens on 1883" wait_for 20 'nc -z broker 1883' gateway-l3
expect_fail "attacker (plant network) cannot reach the PLC (segmentation)" on attacker -- 'nc -z -w 2 plc 4840'
finish
