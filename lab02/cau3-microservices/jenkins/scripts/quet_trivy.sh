#!/usr/bin/env bash
set -euo pipefail

goc="$WORKSPACE/cau3-microservices"
bao_cao="$goc/bao-cao"
mkdir -p "$bao_cao"

trivy() {
  docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v trivy-cache:/root/.cache \
    -v "$WORKSPACE:$WORKSPACE" \
    "${TRIVY_IMAGE:-aquasec/trivy:0.77.0}" "$@"
}

case "${1:-}" in
  image)
    for dv in san-pham don-hang cong-vao; do
      anh="$REGISTRY/$dv:$TAG"
      echo "== Trivy quet image $anh =="
      trivy image --no-progress --severity HIGH,CRITICAL --ignore-unfixed --format table "$anh" | tee "$bao_cao/trivy-image-$dv.txt"
      trivy image --no-progress --quiet --severity CRITICAL --ignore-unfixed --exit-code 1 "$anh"
    done
    ;;
  ma-nguon)
    echo "== Trivy quet thu vien, secret va cau hinh (Dockerfile, Kubernetes) =="
    trivy fs --no-progress --scanners vuln,secret,misconfig \
      --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 \
      --skip-dirs "**/ha-tang" --skip-dirs "**/jenkins" \
      "$goc" | tee "$bao_cao/trivy-ma-nguon.txt"
    ;;
  *)
    echo "Cach dung: quet_trivy.sh image|ma-nguon" >&2
    exit 2
    ;;
esac
