#!/bin/bash
# Node attestation: each host proves it is a legitimate node (here: join tokens, the manual method).
. "$(dirname "$0")/lib.sh"
title "04 · Install SPIRE agents (node attestation with join tokens)"
join() { # host server node-name
  local h=$1 srv=$2 node=$3
  say "$h -> SPIRE server $srv"
  local tok; tok=$(on "$srv" -- "spire-server token generate -spiffeID spiffe://$TD/node/martorell/$node -ttl 600" | awk '/Token/{print $2}')
  on "$srv" -- 'spire-server bundle show' > /tmp/spiffe-ot-it-b.pem
  on "$h" -- 'mkdir -p /var/lib/spire /etc/spire /run/spire/agent'
  docker cp /tmp/spiffe-ot-it-b.pem "spiffe-ot-it-$h-1:/var/lib/spire/bootstrap-bundle.pem"
  on "$h" -- "sed 's/__NAME__/agent/;s/__SERVER__/$srv/' /conf/agent.conf.tmpl > /etc/spire/agent.conf"
  bg "$h" root /var/log/spire-agent.log "spire-agent run -config /etc/spire/agent.conf -joinToken $tok"
  expect_ok "$h agent attested" wait_for 30 'spire-agent healthcheck -socketPath /run/spire/agent/agent.sock' "$h"
}
join gateway-l3 spire-plant gateway-l3
join broker     spire-plant broker
join gateway-l4 spire-central gateway-l4    # line 4: no local server, talks to the data centre
join historian  spire-central historian
on spire-plant -- 'spire-server agent list | grep -E "SPIFFE ID|Expiration"'
on spire-central -- 'spire-server agent list | grep -E "SPIFFE ID|Expiration"'
finish
