variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet ID for the k3s EC2 node"
  type        = string
}

variable "k3s_security_group_id" {
  description = "Security Group ID for the k3s EC2 node"
  type        = string
}

variable "ec2_instance_profile_name" {
  description = "IAM Instance Profile name for SSM, ESO, and media S3"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type (8 GB RAM x86_64)"
  type        = string
  default     = "t3a.large"
}

variable "root_volume_size" {
  description = "Root EBS gp3 volume size in GB"
  type        = number
  default     = 40
}

variable "gitops_repo_url" {
  description = "Git URL for quickmunch-gitops repository"
  type        = string
}

variable "gitops_target_revision" {
  description = "Git branch/tag for Argo CD root Application"
  type        = string
  default     = "main"
}

variable "gitops_path" {
  description = "Path inside quickmunch-gitops containing root Argo CD Applications"
  type        = string
  default     = "bootstrap/prod-apps"
}