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