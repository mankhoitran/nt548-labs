provider "aws" {
  region = "us-east-1"
}

variables {
  ten_du_an           = "nt548-test"
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidr  = "10.0.1.0/24"
  private_subnet_cidr = "10.0.2.0/24"
  az                  = "us-east-1a"
  so_ngay_giu_log     = 1
}

run "tc14_s3_luu_flow_log" {
  module {
    source = "./modules/flow_logs"
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.flow_logs.block_public_acls,
      aws_s3_bucket_public_access_block.flow_logs.block_public_policy,
      aws_s3_bucket_public_access_block.flow_logs.ignore_public_acls,
      aws_s3_bucket_public_access_block.flow_logs.restrict_public_buckets,
    ])
    error_message = "TC14: bucket flow log phai chan moi truy cap public"
  }

  assert {
    condition     = aws_s3_bucket_ownership_controls.flow_logs.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "TC14: bucket flow log phai tat ACL (BucketOwnerEnforced)"
  }

  assert {
    condition     = aws_s3_bucket_lifecycle_configuration.flow_logs.rule[0].expiration[0].days == 1
    error_message = "TC14: bucket flow log phai tu xoa log cu theo so ngay cau hinh"
  }

  assert {
    condition     = one(aws_s3_bucket_server_side_encryption_configuration.flow_logs.rule).apply_server_side_encryption_by_default[0].sse_algorithm == "AES256"
    error_message = "TC14: bucket flow log phai duoc ma hoa"
  }
}

run "tc14_vpc_bat_flow_log" {
  module {
    source = "./modules/vpc"
  }

  variables {
    bat_flow_log        = true
    flow_log_bucket_arn = run.tc14_s3_luu_flow_log.bucket_arn
  }

  assert {
    condition     = length(aws_flow_log.vpc) == 1 && aws_flow_log.vpc[0].vpc_id == aws_vpc.chinh.id
    error_message = "TC14: VPC phai co flow log"
  }

  assert {
    condition     = aws_flow_log.vpc[0].traffic_type == "ALL" && aws_flow_log.vpc[0].log_destination == run.tc14_s3_luu_flow_log.bucket_arn
    error_message = "TC14: flow log phai ghi moi luong (ALL) vao dung bucket S3"
  }
}

run "kiem_tra_flow_log_thieu_bucket" {
  command = plan

  module {
    source = "./modules/vpc"
  }

  variables {
    bat_flow_log = true
  }

  expect_failures = [
    aws_flow_log.vpc,
  ]
}
