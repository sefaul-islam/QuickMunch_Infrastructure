resource "aws_db_subnet_group" "postgres" {
  name        = "${var.project_name}-${var.environment}-db-subnet-group"
  description = "Private subnets for QuickMunch RDS PostgreSQL"
  subnet_ids  = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-${var.environment}-db-subnet-group"
  }
}

resource "aws_db_instance" "postgres" {
  identifier = "${var.project_name}-${var.environment}-postgres"

  engine                    = "postgres"
  engine_version            = "17"
  auto_minor_version_upgrade = true

  instance_class    = var.instance_class
  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "quickmunchdb"
  username = var.db_master_username
  password = var.db_master_password

  db_subnet_group_name   = aws_db_subnet_group.postgres.name
  vpc_security_group_ids = [var.rds_security_group_id]
  publicly_accessible    = false
  multi_az               = false # Single-AZ for dev cost savings; set true in prod

  backup_retention_period = 7
  backup_window           = "03:00-04:00" # UTC

  # Dev convenience: allows clean `terraform destroy`; set false + final_snapshot_identifier in prod
  skip_final_snapshot = true
  deletion_protection = false

  tags = {
    Name = "${var.project_name}-${var.environment}-postgres"
  }
}

resource "aws_ssm_parameter" "db_host" {
  name        = "/${var.project_name}/${var.environment}/db/host"
  description = "QuickMunch ${var.environment} RDS PostgreSQL hostname"
  type        = "String"
  value       = aws_db_instance.postgres.address
}