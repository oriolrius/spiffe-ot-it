#!/bin/bash
# Nested SPIRE: the plant gets its own server, with an intermediate CA signed by the data centre.
. "$(dirname "$0")/lib.sh"
title "03 · Plant SPIRE server (nested under the central one)"
say "1) The plant needs an identity in the data centre: a one-time join token for its upstream agent"
TOKEN=$(on spire-central -- "spire-server token generate -spiffeID spiffe://$TD/node/martorell/spire-upstream -ttl 600" | awk '/Token/{print $2}')
echo "    token: $TOKEN   (single use, 10 min: an operator types it on the plant server)"
say "2) Bootstrap trust: copy the root bundle to the plant BY HAND (USB, provisioning...)"
on spire-central -- 'spire-server bundle show' > /tmp/spiffe-ot-it-bundle.pem
docker cp /tmp/spiffe-ot-it-bundle.pem spiffe-ot-it-spire-plant-1:/var/lib/spire/bootstrap-bundle.pem 2>/dev/null \
  || { on spire-plant -- 'mkdir -p /var/lib/spire'; docker cp /tmp/spiffe-ot-it-bundle.pem spiffe-ot-it-spire-plant-1:/var/lib/spire/bootstrap-bundle.pem; }
on spire-plant -- "mkdir -p /etc/spire /run/spire/upstream-agent && sed 's/__NAME__/upstream-agent/;s/__SERVER__/spire-central/' /conf/agent.conf.tmpl > /etc/spire/upstream-agent.conf"
bg spire-plant root /var/log/upstream-agent.log "spire-agent run -config /etc/spire/upstream-agent.conf -joinToken $TOKEN"
expect_ok "upstream agent attested to the data centre" wait_for 30 'spire-agent healthcheck -socketPath /run/spire/upstream-agent/agent.sock' spire-plant
say "3) Tell the central server: the process with uid 0 on that node is the plant SPIRE server, and it may act as a CA (-downstream)"
on spire-central -- "spire-server entry create -parentID spiffe://$TD/node/martorell/spire-upstream \
  -spiffeID spiffe://$TD/martorell/spire-server -selector unix:uid:0 -downstream"
sleep 6
bg spire-plant root /var/log/spire-server.log 'spire-server run -config /conf/server-plant.conf'
expect_ok "plant server healthy (got its intermediate CA from the data centre)" wait_for 40 'spire-server healthcheck' spire-plant
say "The plant bundle is the same root: one trust domain, two issuers"
on spire-plant -- 'spire-server bundle show' > /tmp/spiffe-ot-it-plant-bundle.pem
expect_ok "plant bundle == central bundle" cmp -s /tmp/spiffe-ot-it-plant-bundle.pem /tmp/spiffe-ot-it-bundle.pem
on spire-plant -- 'grep -i -m3 "upstream\|X509 CA" /var/log/spire-server.log | cut -c1-220'
finish
