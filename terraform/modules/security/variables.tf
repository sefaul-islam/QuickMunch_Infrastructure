variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where security groups are created"
  type        = string
}
variable "github_frontend_repo" {
  description = "GitHub repository (owner/repo) for QuickMunch frontend CI/CD"
  type        = string
}

variable "frontend_bucket_arn" {
  description = "ARN of the frontend S3 bucket"
  type        = string
}

variable "frontend_distribution_arn" {
  description = "ARN of the frontend CloudFront distribution"
  type        = string
}
variable "aws_region" {
  description = "AWS region for scoped SSM parameter ARNs"
  type        = string
}

variable "media_bucket_arn" {
  description = "ARN of the media S3 bucket for restaurant-service presigned URLs"
  type        = string
}
variable "db_master_username" {
  description = "Master username for RDS PostgreSQL"
  type        = string
  default     = "postgres"
}

variable "db_master_password" {
  description = "Master password for RDS PostgreSQL"
  type        = string
  sensitive   = true
}

variable "smtp_username" {
  description = "SMTP username for notification-service"
  type        = string
  sensitive   = true
}

variable "smtp_password" {
  description = "SMTP password/app password for notification-service"
  type        = string
  sensitive   = true
}

variable "sslcommerz_store_id" {
  description = "SSLCommerz store ID for payment-service"
  type        = string
  sensitive   = true
}

variable "sslcommerz_store_password" {
  description = "SSLCommerz store password for payment-service"
  type        = string
  sensitive   = true
}