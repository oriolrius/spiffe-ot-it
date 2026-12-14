#!/bin/bash
. "$(dirname "$0")/lib.sh"
title "k99 · Remove the cluster"
docker rm -f $NODE >/dev/null 2>&1
# k0s data is owned by root: delete it from a container
docker run --rm -v "$K8S/.k0s-data:/d" k0sproject/k0s:v1.37.4-k0s.0 sh -c 'rm -rf /d/* /d/.[!.]*' 2>/dev/null
rm -f "$KUBECONFIG"
