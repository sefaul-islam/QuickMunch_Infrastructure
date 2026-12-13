locals {
  ssm_prefix = "/${var.project_name}/${var.environment}"

  ssm_secret_names = toset([
    "db/user-service-username",
    "db/user-service-password",
    "db/restaurant-service-username",
    "db/restaurant-service-password",
    "db/order-service-username",
    "db/order-service-password",
    "db/payment-service-username",
    "db/payment-service-password",
    "db/delivery-service-username",
    "db/delivery-service-password",
    "db/keycloak-username",
    "db/keycloak-password",
    "keycloak/admin-username",
    "keycloak/admin-password",
    "keycloak/restaurant-service-client-secret",
    "keycloak/order-service-client-secret",
    "keycloak/delivery-service-client-secret",
    "rabbitmq/username",
    "rabbitmq/password",
    "redis/password",
    "smtp/username",
    "smtp/password",
    "sslcommerz/store-id",
    "sslcommerz/store-password",
    "google-maps/api-key",
  ])
}

resource "aws_ssm_parameter" "secrets" {
  for_each = local.ssm_secret_names

  name        = "${local.ssm_prefix}/${each.value}"
  description = "QuickMunch ${var.environment} secret placeholder (populated out-of-band)"
  type        = "SecureString"
  value       = "CHANGE_ME_OUT_OF_BAND"

  lifecycle {
    ignore_changes = [value]
  }
}