#!/usr/bin/env bash
set -euo pipefail

vung="${AWS_REGION:-us-east-1}"
tai_khoan="$(aws sts get-caller-identity --query Account --output text)"
bucket="nt548-lab02-tfstate-${tai_khoan}"

if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
  echo "Da co bucket luu state: $bucket"
else
  echo "Tao bucket luu state: $bucket"
  if [ "$vung" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$bucket" --region "$vung" >/dev/null
  else
    aws s3api create-bucket --bucket "$bucket" --region "$vung" \
      --create-bucket-configuration "LocationConstraint=$vung" >/dev/null
  fi
  aws s3api wait bucket-exists --bucket "$bucket"
  aws s3api put-public-access-block --bucket "$bucket" \
    --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  aws s3api put-bucket-versioning --bucket "$bucket" --versioning-configuration Status=Enabled
  aws s3api put-bucket-encryption --bucket "$bucket" \
    --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
fi

if [ -n "${GITHUB_ENV:-}" ]; then
  echo "BUCKET_STATE=$bucket" >> "$GITHUB_ENV"
fi
echo "$bucket"
