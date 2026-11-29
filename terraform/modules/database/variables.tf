variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs across at least 2 AZs for RDS"
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "Security Group ID allowing PostgreSQL 5432 from k3s node"
  type        = string
}

variable "instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Initial RDS storage in GB"
  type        = number
  default     = 20
}

variable "db_master_username" {
  description = "Master PostgreSQL username"
  type        = string
  default     = "postgres"
}

variable "db_master_password" {
  description = "Master PostgreSQL password (supply via tfvars or TF_VAR_, never commit)"
  type        = string
  sensitive   = true
}