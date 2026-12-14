#!/bin/bash
# Ordinary application deployment. The identities appear on their own.
. "$(dirname "$0")/lib.sh"
title "k03 · Deploy broker, ingest, dashboard (dades) and intrus (altres)"
for ns in dades altres; do
  kq -n $ns create configmap apps --from-file="$ROOT/poc/apps/mqtt_probe.py" --from-file="$ROOT/poc/apps/spiffe_tls.py" --dry-run=client -o yaml | kq apply -f - >/dev/null
  kq -n $ns create configmap helper-conf --from-file=helper.conf="$K8S/manifests/helper-conf.tmpl" --dry-run=client -o yaml | kq apply -f - >/dev/null
done
k apply -f "$K8S/manifests/30-broker.yaml" -f "$K8S/manifests/40-ingest.yaml" -f "$K8S/manifests/41-dashboard.yaml" -f "$K8S/manifests/42-intrus.yaml"
expect_ok "pods running" wait_cmd 180 kubectl -n dades wait --for=condition=Ready pod --all --timeout=5s
say "Entries created by the controller manager (nobody typed entry create):"
srv entry show | grep -E "SPIFFE ID +: spiffe://fabrica.example/cpd" | sort
expect_ok "one entry per pod in dades (broker, ingest, dashboard)" sh -c '[ $(kubectl -n spire-mgmt exec spire-server-0 -c spire-server -- /opt/spire/bin/spire-server entry show | grep -c "spiffe://fabrica.example/cpd/ns/dades") -eq 3 ]'
expect_ok "dashboard pod has its SVID files" wait_cmd 60 kubectl -n dades exec deploy/dashboard -c app -- test -s /run/svid/svid.pem
k -n dades exec deploy/dashboard -c app -- /bin/sh -c 'openssl x509 -in /run/svid/svid.pem -noout -subject -enddate -ext subjectAltName'
finish
