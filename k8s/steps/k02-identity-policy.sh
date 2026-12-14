#!/bin/bash
# The identity policy is ONE Kubernetes object (ClusterSPIFFEID). No `entry create` per workload.
. "$(dirname "$0")/lib.sh"
title "k02 · Identity policy as code: namespaces + one ClusterSPIFFEID"
run cat "$K8S/manifests/20-clusterspiffeid.yaml"
k apply -f "$K8S/manifests/10-namespaces.yaml" -f "$K8S/manifests/20-clusterspiffeid.yaml"
before=$(entries); echo "    registration entries now: $before"
finish
