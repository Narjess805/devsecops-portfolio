locals {
  prefix = "${var.project}-${var.environment}"
}

resource "aws_kms_key" "dynamodb" {
  description         = "Clé KMS (${var.environment})"
  enable_key_rotation = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AdminAccount"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::000000000000:root" }
      Action    = "kms:*"
      Resource  = "*"
    }]
  })
}

resource "aws_s3_bucket" "this" {
  #checkov:skip=CKV_AWS_144:Replication inter-regions inutile pour un lab local
  #checkov:skip=CKV2_AWS_61:Cycle de vie non necessaire pour ce lab
  #checkov:skip=CKV2_AWS_62:Notifications d'evenements non necessaires pour ce lab
  #checkov:skip=CKV_AWS_18:Logging d'acces non necessaire pour ce lab
  bucket = "${local.prefix}-bucket"
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.dynamodb.arn
    }
  }
}

resource "aws_sqs_queue" "this" {
  name                    = "${local.prefix}-queue"
  sqs_managed_sse_enabled = true
}

resource "aws_dynamodb_table" "this" {
  #checkov:skip=CKV_AWS_28:PITR active uniquement en prod (cout)
  name         = "${local.prefix}-table"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "Id"

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.dynamodb.arn
  }

  point_in_time_recovery {
    enabled = var.enable_pitr
  }

  attribute {
    name = "Id"
    type = "S"
  }
}

resource "aws_s3_bucket_public_access_block" "bad" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}
