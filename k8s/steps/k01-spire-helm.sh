#!/bin/bash
# SPIRE server + agents + CSI driver + controller manager: two helm commands and a values file.
. "$(dirname "$0")/lib.sh"
title "k01 · SPIRE with the official Helm chart"
run cat "$K8S/values.yaml"
run helm repo add spiffe https://spiffe.github.io/helm-charts-hardened/ --force-update >/dev/null
run helm upgrade --install spire-crds spiffe/spire-crds -n spire-mgmt --create-namespace --wait
run helm upgrade --install spire spiffe/spire --version 0.31.1 -n spire-mgmt -f "$K8S/values.yaml" --wait --timeout 6m
k get pods -n spire-mgmt; k get pods -n spire-system
say "Node attestation: k8s_psat (the kubelet's projected service account token). No join token, no bundle copied by hand:"
expect_ok "agent attested with k8s_psat" wait_cmd 90 sh -c "kubectl -n spire-mgmt exec spire-server-0 -c spire-server -- /opt/spire/bin/spire-server agent list | grep -q k8s_psat"
srv agent list | grep -E "SPIFFE ID|Attestation"
finish
