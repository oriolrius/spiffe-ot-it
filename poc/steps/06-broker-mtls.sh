#!/bin/bash
# Broker gets an SVID through spiffe-helper and opens an mTLS listener (old listener still on).
. "$(dirname "$0")/lib.sh"
title "06 · Broker: X.509-SVID + mutual TLS listener on 8883"
on broker -- "mkdir -p /run/svid && chown mosquitto /run/svid && sed 's#__AGENT__#agent#;s#__DIR__#/run/svid#;s#__CMD__#cmd = \"pkill\"\ncmd_args = \"-HUP -x mosquitto\"#' /conf/helper.conf.tmpl > /etc/spiffe-helper.conf && cat /etc/spiffe-helper.conf"
bg broker mosquitto /tmp/spiffe-helper.log 'spiffe-helper -config /etc/spiffe-helper.conf'
expect_ok "broker SVID written to /run/svid" wait_for 30 'test -s /run/svid/svid.pem' broker
on broker -- '/apps/svid_info.sh /run/svid/svid.pem'
on broker -- 'cp /conf/listener-mtls.conf /etc/mosquitto/listeners.d/ && pkill -x mosquitto; sleep 1'
bg broker root /var/log/mosquitto.log 'mosquitto -c /conf/mosquitto-base.conf'
expect_ok "broker listens on 8883 (mTLS)" wait_for 20 'nc -z broker 8883' gateway-l3
finish
