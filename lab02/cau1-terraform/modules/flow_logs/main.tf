data "aws_caller_identity" "hien_tai" {}

data "aws_region" "hien_tai" {}

data "aws_partition" "hien_tai" {}

locals {
  ten_bucket = "${var.ten_du_an}-flow-logs-${data.aws_caller_identity.hien_tai.account_id}"
  arn_bucket = "arn:${data.aws_partition.hien_tai.partition}:s3:::${local.ten_bucket}"
}

resource "aws_s3_bucket_public_access_block" "flow_logs" {
  bucket                  = local.ten_bucket
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "flow_logs" {
  bucket = local.ten_bucket

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "flow_logs" {
  bucket = local.ten_bucket

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "flow_logs" {
  bucket = local.ten_bucket

  rule {
    id     = "xoa-log-cu"
    status = "Enabled"

    filter {}

    expiration {
      days = var.so_ngay_giu_log
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

data "aws_iam_policy_document" "ghi_flow_log" {
  statement {
    sid       = "AWSLogDeliveryWrite"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${local.arn_bucket}/AWSLogs/${data.aws_caller_identity.hien_tai.account_id}/*"]

    principals {
      type        = "Service"
      identifiers = ["delivery.logs.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.hien_tai.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:${data.aws_partition.hien_tai.partition}:logs:${data.aws_region.hien_tai.region}:${data.aws_caller_identity.hien_tai.account_id}:*"]
    }
  }

  statement {
    sid       = "AWSLogDeliveryAclCheck"
    effect    = "Allow"
    actions   = ["s3:GetBucketAcl"]
    resources = [local.arn_bucket]

    principals {
      type        = "Service"
      identifiers = ["delivery.logs.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.hien_tai.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:${data.aws_partition.hien_tai.partition}:logs:${data.aws_region.hien_tai.region}:${data.aws_caller_identity.hien_tai.account_id}:*"]
    }
  }

  statement {
    sid       = "ChiChoPhepHttps"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [local.arn_bucket, "${local.arn_bucket}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "flow_logs" {
  bucket = local.ten_bucket
  policy = data.aws_iam_policy_document.ghi_flow_log.json

  depends_on = [aws_s3_bucket_public_access_block.flow_logs]
}
