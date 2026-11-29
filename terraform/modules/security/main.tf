# -----------------------------------------------------------------------------
# EC2 / k3s Node Security Group
# -----------------------------------------------------------------------------
resource "aws_security_group" "k3s_node" {
  name        = "${var.project_name}-${var.environment}-k3s-sg"
  description = "Security group for QuickMunch k3s EC2 node (HTTP/HTTPS only, no SSH)"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-${var.environment}-k3s-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "k3s_http" {
  security_group_id = aws_security_group.k3s_node.id
  description       = "Allow HTTP for ingress redirect / ACME challenge"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "k3s_https" {
  security_group_id = aws_security_group.k3s_node.id
  description       = "Allow HTTPS to k3s Ingress (api-gateway & keycloak)"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "k3s_all_outbound" {
  security_group_id = aws_security_group.k3s_node.id
  description       = "Allow outbound traffic (image pulls, AWS APIs, SSM, SMTP, RDS)"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# -----------------------------------------------------------------------------
# RDS PostgreSQL Security Group
# -----------------------------------------------------------------------------
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-${var.environment}-rds-sg"
  description = "Allow PostgreSQL (5432) only from k3s node security group"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-${var.environment}-rds-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "rds_postgres_from_k3s" {
  security_group_id            = aws_security_group.rds.id
  description                  = "PostgreSQL from k3s EC2 node"
  referenced_security_group_id = aws_security_group.k3s_node.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}