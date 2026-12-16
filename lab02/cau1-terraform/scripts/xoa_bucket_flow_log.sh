#!/usr/bin/env bash
set -euo pipefail

ten_du_an="${1:?Cach dung: xoa_bucket_flow_log.sh <ten_du_an>}"
tai_khoan="$(aws sts get-caller-identity --query Account --output text)"
bucket="${ten_du_an}-flow-logs-${tai_khoan}"

if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
  aws s3 rb "s3://$bucket" --force
  echo "Da xoa bucket Flow Logs: $bucket"
else
  echo "Khong co bucket $bucket, bo qua."
fi
