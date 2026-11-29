output "k3s_security_group_id" {
  description = "Security Group ID for the k3s EC2 node"
  value       = aws_security_group.k3s_node.id
}

output "rds_security_group_id" {
  description = "Security Group ID for RDS PostgreSQL"
  value       = aws_security_group.rds.id
}
output "github_frontend_deploy_role_arn" {
  description = "IAM Role ARN for GitHub Actions OIDC frontend deployment"
  value       = aws_iam_role.github_frontend_deploy.arn
}
output "ec2_instance_profile_name" {
  description = "IAM Instance Profile name for the k3s EC2 node"
  value       = aws_iam_instance_profile.k3s_ec2.name
}

output "ec2_iam_role_arn" {
  description = "IAM Role ARN attached to the k3s EC2 node"
  value       = aws_iam_role.k3s_ec2.arn
}

output "ssm_parameter_prefix" {
  description = "SSM Parameter Store prefix for QuickMunch secrets"
  value       = local.ssm_prefix
}