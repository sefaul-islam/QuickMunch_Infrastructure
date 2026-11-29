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