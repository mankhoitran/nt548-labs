#!/usr/bin/env bash
set -euo pipefail

goc="$WORKSPACE/cau3-microservices"
ten_mien="${NAMESPACE:-nt548}"
tam="$(mktemp -d)"
trap 'rm -rf "$tam"' EXIT

cp "$goc"/k8s/*.yaml "$tam"/
sed -i "s#:khoi-tao#:${TAG}#g" "$tam"/*.yaml

kubectl apply -f "$tam/00-namespace.yaml"
kubectl apply -f "$tam"

for dv in san-pham don-hang cong-vao; do
  kubectl -n "$ten_mien" rollout status "deployment/$dv" --timeout=180s
done

kubectl -n "$ten_mien" get deployments,pods,services,networkpolicies -o wide
