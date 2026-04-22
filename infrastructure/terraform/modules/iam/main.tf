# IAM Module — AWS Roles & Policies
variable "app_name" { type = string }
variable "environment" { type = string }
variable "eks_cluster_arn" { type = string }
variable "s3_bucket_arns" { type = list(string) }

resource "aws_iam_role" "app" {
  name               = "${var.app_name}-${var.environment}-app-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Service = "pods.eks.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "app_s3" {
  name = "${var.app_name}-${var.environment}-s3-policy"
  role = aws_iam_role.app.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:ListBucket"]
      Resource = concat(var.s3_bucket_arns, [for arn in var.s3_bucket_arns : "${arn}/*"])
    }]
  })
}

resource "aws_iam_role" "cicd" {
  name               = "${var.app_name}-${var.environment}-cicd-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "codebuild.amazonaws.com" }
    }]
  })
}

output "app_role_arn"  { value = aws_iam_role.app.arn }
output "app_role_name" { value = aws_iam_role.app.name }
output "cicd_role_arn" { value = aws_iam_role.cicd.arn }
