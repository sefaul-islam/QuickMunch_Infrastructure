variable "aws_region" {

  description = "Aws region for QuickMunch infrastructure"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {

  description = "Project Identifier"
  type        = string
  default     = "quickmunch"
}


variable "environment" {
  description = "Deployment Environment"
  type        = string
  default     = "dev"

}
variable "github_frontend_repo" {
  description = "GitHub owner/repo for QuickMunch (e.g. your-username/QuickMunch)"
  type        = string
}

variable "db_master_password" {
  description = "Master password for RDS PostgreSQL (set in terraform.tfvars or TF_VAR_db_master_password)"
  type        = string
  sensitive   = true
}

variable "db_master_username" {
  description = "Master username for RDS PostgreSQL"
  type        = string
  default     = "postgres"
}

variable "smtp_username" {
  description = "SMTP username for notification-service"
  type        = string
  sensitive   = true
}

variable "smtp_password" {
  description = "SMTP password for notification-service"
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



variable "gitops_repo_url" {
  description = "Git repository URL for quickmunch-gitops (e.g. https://github.com/sefaul-islam/QuickMunch-GitOps.git)"
  type        = string
  default = "https://github.com/sefaul-islam/QuickMunch-GitOps.git"
}

variable "gitops_path" {
  description = "Path inside quickmunch-gitops for Argo CD root Applications"
  type        = string
  default     = "bootstrap/prod-apps"
}