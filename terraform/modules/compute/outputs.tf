output "ec2_instance_id" {
  description = "EC2 instance ID (used for AWS SSM Session Manager)"
  value       = aws_instance.k3s.id
}

output "ec2_public_ip" {
  description = "Static Elastic IP of the k3s EC2 node"
  value       = aws_eip.k3s.public_ip
}