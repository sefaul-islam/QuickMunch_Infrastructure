data "aws_caller_identity" "current" {}

locals {
  buckets = {
    frontend = {
      name          = "${var.project_name}-${var.environment}-frontend-${data.aws_caller_identity.current.account_id}"
      force_destroy = true # Safe: rebuilt from QuickMunch CI on every deploy
    }
    media = {
      name          = "${var.project_name}-${var.environment}-media-${data.aws_caller_identity.current.account_id}"
      force_destroy = false # Protects uploaded restaurant/application images
    }
  }
}

resource "aws_s3_bucket" "this" {
  for_each = local.buckets

  bucket        = each.value.name
  force_destroy = each.value.force_destroy

  tags = {
    Name = each.value.name
    Role = each.key
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  for_each = aws_s3_bucket.this

  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = aws_s3_bucket.this

  bucket = each.value.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}