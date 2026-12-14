#!/bin/bash
# Workload registration: which process on which node gets which SPIFFE ID. Short TTLs for the demo.
. "$(dirname "$0")/lib.sh"
title "05 · Registration entries (the policy: selectors -> SPIFFE ID)"
on spire-plant -- "spire-server entry create -parentID spiffe://$TD/node/martorell/broker \
  -spiffeID spiffe://$TD/martorell/mqtt-broker -selector unix:user:mosquitto -dns broker -x509SVIDTTL 300"
on spire-plant -- "spire-server entry create -parentID spiffe://$TD/node/martorell/gateway-l3 \
  -spiffeID spiffe://$TD/martorell/linia3/collector-opcua -selector unix:uid:1001 -dns linia3-collector -x509SVIDTTL 120"
on spire-central -- "spire-server entry create -parentID spiffe://$TD/node/martorell/gateway-l4 \
  -spiffeID spiffe://$TD/martorell/linia4/collector-opcua -selector unix:uid:1001 -dns linia4-collector -x509SVIDTTL 120"
on spire-central -- "spire-server entry create -parentID spiffe://$TD/node/martorell/historian \
  -spiffeID spiffe://$TD/it/historian -selector unix:uid:1003 -dns historian-it -x509SVIDTTL 300"
say "Agents pull new entries every few seconds"
expect_ok "collector uid on gateway-l3 can fetch its SVID" wait_for 40 'su collector -s /bin/sh -c "spire-agent api fetch x509 -socketPath /run/spire/agent/agent.sock"' gateway-l3
on gateway-l3 collector -- 'spire-agent api fetch x509 -socketPath /run/spire/agent/agent.sock | head -8'
finish
