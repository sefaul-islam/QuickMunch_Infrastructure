output "vpc_id" {
  value = module.networking.vpc_id
}

output "ec2_instance_id" {
  description = "Connect via: aws ssm start-session --target <id> --region ap-south-1"
  value       = module.compute.ec2_instance_id
}

output "ec2_public_ip" {
  value = module.compute.ec2_public_ip
}

output "rds_endpoint" {
  value = module.database.rds_endpoint
}

output "rds_address" {
  value = module.database.rds_address
}

output "frontend_s3_bucket" {
  value = module.storage.frontend_bucket_id
}

output "frontend_cloudfront_domain" {
  value = module.cdn.frontend_domain_name
}

output "frontend_cloudfront_distribution_id" {
  value = module.cdn.frontend_distribution_id
}

output "media_s3_bucket" {
  value = module.storage.media_bucket_id
}

output "media_cloudfront_domain" {
  description = "Use https://<domain> as VITE_MEDIA_BASE_URL"
  value       = module.cdn.media_domain_name
}

output "github_frontend_deploy_role_arn" {
  value = module.security.github_frontend_deploy_role_arn
}

output "ec2_iam_role_arn" {
  value = module.security.ec2_iam_role_arn
}

output "ssm_parameter_prefix" {
  value = module.security.ssm_parameter_prefix
}