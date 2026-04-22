# Storage Module — AWS S3
variable "app_name" { type = string }
variable "environment" { type = string }

locals {
  buckets = {
    app    = "${var.app_name}-${var.environment}-app"
    assets = "${var.app_name}-${var.environment}-assets"
    logs   = "${var.app_name}-${var.environment}-logs"
  }
}

resource "aws_s3_bucket" "buckets" {
  for_each = local.buckets
  bucket   = each.value
  tags     = { Name = each.value, Purpose = each.key }
}

resource "aws_s3_bucket_versioning" "buckets" {
  for_each = aws_s3_bucket.buckets
  bucket   = each.value.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "buckets" {
  for_each = aws_s3_bucket.buckets
  bucket   = each.value.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}

resource "aws_s3_bucket_public_access_block" "buckets" {
  for_each                = aws_s3_bucket.buckets
  bucket                  = each.value.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "bucket_names" { value = { for k, v in aws_s3_bucket.buckets : k => v.bucket } }
output "bucket_arns"  { value = [for v in aws_s3_bucket.buckets : v.arn] }
