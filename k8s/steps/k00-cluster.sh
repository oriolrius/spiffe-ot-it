#!/bin/bash
# A one-node Kubernetes (k0s) in a container: it plays the IT data platform cluster.
. "$(dirname "$0")/lib.sh"
title "k00 · Kubernetes cluster (k0s, controller + worker in one container)"
mkdir -p "$K8S/.k0s-data"
run docker run -d --name $NODE --hostname $NODE --privileged --cgroupns=host \
  -v /sys/fs/cgroup:/sys/fs/cgroup:rw -v "$K8S/.k0s-data:/var/lib/k0s" \
  k0sproject/k0s:v1.37.4-k0s.0 k0s controller --enable-worker --no-taints \
  --kubelet-extra-args="--eviction-hard=nodefs.available<1%,imagefs.available<1%,memory.available<100Mi --image-gc-high-threshold=99 --image-gc-low-threshold=98" >/dev/null
expect_ok "k0s API up" wait_cmd 120 docker exec $NODE k0s kubectl get --raw /readyz
docker exec $NODE k0s kubeconfig admin > "$KUBECONFIG"
expect_ok "node Ready" wait_cmd 180 sh -c "kubectl get nodes | grep -q ' Ready'"
k get nodes -o wide
say "(lab: eviction limits lowered because the host disk is 94% full)"
say "Load the PoC image into the node (no registry): docker save | ctr import"
docker save spiffe-ot-it:base | docker exec -i $NODE k0s ctr -n k8s.io images import - >/dev/null
expect_ok "image spiffe-ot-it:base in the node" sh -c "docker exec $NODE k0s ctr -n k8s.io images ls -q | grep -q spiffe-ot-it:base"
finish
