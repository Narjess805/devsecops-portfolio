locals {
  prefix = "${var.project}-${var.environment}"
}

resource "aws_s3_bucket" "this" {
  bucket = "${local.prefix}-bucket"
}

resource "aws_sqs_queue" "this" {
  name = "${local.prefix}-queue"
}

resource "aws_kms_key" "dynamodb" {
  description         = "Clé KMS DynamoDB (${var.environment})"
  enable_key_rotation = true
}

resource "aws_dynamodb_table" "this" {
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
