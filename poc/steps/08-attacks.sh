#!/bin/bash
# Close the legacy listener and try the attacks again.
. "$(dirname "$0")/lib.sh"
title "08 · Attacks after SPIFFE + authorization rules"
on broker -- 'rm /etc/mosquitto/listeners.d/listener-legacy.conf /etc/mosquitto/passwd && pkill -x mosquitto; sleep 1'
bg broker root /var/log/mosquitto.log 'mosquitto -c /conf/mosquitto-base.conf'
wait_for 20 'nc -z broker 8883' gateway-l3
expect_fail "stolen password: legacy port closed" on attacker -- 'python3 /apps/mqtt_probe.py --mode password --user gateway --password Planta2019 --sub "fabrica/#" --timeout 4'
expect_fail "TLS without client certificate is refused" on attacker -- 'python3 /apps/mqtt_probe.py --mode notls-cert --sub "fabrica/#" --timeout 4'
say "An intruder process on the gateway itself (other uid) asks the agent for an identity:"
expect_fail "intruder (uid 1002) gets NO SVID from the Workload API" on gateway-l3 intruder -- 'spire-agent api fetch x509 -socketPath /run/spire/agent/agent.sock -timeout 5s'
expect_fail "intruder cannot read the collector key file (0700 dir)" on gateway-l3 intruder -- 'cat /run/svid/collector/svid_key.pem'
say "Authentication is not authorization: valid identities, forbidden actions"
expect_fail "line 3 collector cannot write line 4 topics" on gateway-l3 collector -- 'python3 /apps/mqtt_probe.py --mode mtls --certdir /run/svid/collector --pub fabrica/martorell/linia4/telemetry "{\"fake\":1}"'
expect_fail "historian (read-only) cannot publish" on historian historian -- 'python3 /apps/mqtt_probe.py --mode mtls --certdir /run/svid/historian --pub fabrica/martorell/linia3/telemetry "{\"fake\":1}"'
expect_ok   "line 3 collector can write its own topic" on gateway-l3 collector -- 'python3 /apps/mqtt_probe.py --mode mtls --certdir /run/svid/collector --pub fabrica/martorell/linia3/telemetry "{\"probe\":1}"'
finish
