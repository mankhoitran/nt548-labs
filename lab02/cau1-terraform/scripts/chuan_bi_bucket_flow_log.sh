#!/usr/bin/env bash
set -euo pipefail

ten_du_an="${1:?Cach dung: chuan_bi_bucket_flow_log.sh <ten_du_an>}"
vung="${AWS_REGION:-us-east-1}"
tai_khoan="$(aws sts get-caller-identity --query Account --output text)"
bucket="${ten_du_an}-flow-logs-${tai_khoan}"

if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
  echo "Da co bucket Flow Logs: $bucket"
else
  echo "Tao bucket Flow Logs: $bucket"
  if [ "$vung" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$bucket" --region "$vung" >/dev/null
  else
    aws s3api create-bucket --bucket "$bucket" --region "$vung" \
      --create-bucket-configuration "LocationConstraint=$vung" >/dev/null
  fi
  aws s3api wait bucket-exists --bucket "$bucket"
fi
