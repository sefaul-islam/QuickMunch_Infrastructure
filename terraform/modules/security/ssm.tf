resource "random_password" "internal" {
  for_each = toset([
    "keycloak_admin",
    "keycloak_restaurant_client",
    "keycloak_order_client",
    "rabbitmq",
    "redis",
  ])

  length  = 24
  special = false
}

locals {
  ssm_prefix = "/${var.project_name}/${var.environment}"

  ssm_secrets = {
    "db/user-service-username"                 = var.db_master_username
    "db/user-service-password"                 = var.db_master_password
    "db/restaurant-service-username"           = var.db_master_username
    "db/restaurant-service-password"           = var.db_master_password
    "db/order-service-username"                = var.db_master_username
    "db/order-service-password"                = var.db_master_password
    "db/payment-service-username"              = var.db_master_username
    "db/payment-service-password"              = var.db_master_password
    "db/keycloak-username"                     = var.db_master_username
    "db/keycloak-password"                     = var.db_master_password
    "keycloak/admin-username"                  = "admin"
    "keycloak/admin-password"                  = random_password.internal["keycloak_admin"].result
    "keycloak/restaurant-service-client-secret" = random_password.internal["keycloak_restaurant_client"].result
    "keycloak/order-service-client-secret"      = random_password.internal["keycloak_order_client"].result
    "rabbitmq/username"                        = "quickmunch"
    "rabbitmq/password"                        = random_password.internal["rabbitmq"].result
    "redis/password"                           = random_password.internal["redis"].result
    "smtp/username"                            = var.smtp_username
    "smtp/password"                            = var.smtp_password
    "sslcommerz/store-id"                      = var.sslcommerz_store_id
    "sslcommerz/store-password"                = var.sslcommerz_store_password
  }
}

resource "aws_ssm_parameter" "secrets" {
  for_each = nonsensitive(toset(keys(local.ssm_secrets)))

  name        = "${local.ssm_prefix}/${each.key}"
  description = "QuickMunch ${var.environment} runtime secret (managed by Terraform)"
  type        = "SecureString"
  value       = each.value
}