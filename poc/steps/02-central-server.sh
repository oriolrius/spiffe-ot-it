#!/bin/bash
# Root of trust: SPIRE server in the IT data centre.
. "$(dirname "$0")/lib.sh"
title "02 · SPIRE server in the data centre (trust domain $TD)"
on spire-central -- 'cat /conf/server-central.conf'
bg spire-central root /var/log/spire-server.log 'spire-server run -config /conf/server-central.conf'
expect_ok "central server healthy" wait_for 30 'spire-server healthcheck' spire-central
say "The trust bundle = the root CA certificate(s) every workload uses to verify the others:"
on spire-central -- 'spire-server bundle show | openssl x509 -noout -subject -enddate'
finish
