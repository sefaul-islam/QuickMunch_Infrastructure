
module "networking" {
  source = "../../modules/networking"

  project_name  = var.project_name
  environment   = var.environment
  vpc_cidr      = "10.0.0.0/16"

  public_subnet_cidr = "10.0.1.0/24"

  private_subnet_cidrs = [
    "10.0.2.0/24",
    "10.0.3.0/24"
  ]

  availability_zones = [
    "ap-south-1a",
    "ap-south-1b"
  ]
}

module "storage" {
  source = "../../modules/storage"

  project_name = var.project_name
  environment  = var.environment
}

module "cdn" {
  source = "../../modules/cdn"

  project_name                         = var.project_name
  environment                          = var.environment
  frontend_bucket_id                   = module.storage.frontend_bucket_id
  frontend_bucket_arn                  = module.storage.frontend_bucket_arn
  frontend_bucket_regional_domain_name = module.storage.frontend_bucket_regional_domain_name
  media_bucket_id                      = module.storage.media_bucket_id
  media_bucket_arn                     = module.storage.media_bucket_arn
  media_bucket_regional_domain_name    = module.storage.media_bucket_regional_domain_name
}

module "security" {
  source = "../../modules/security"

  project_name              = var.project_name
  environment               = var.environment
  aws_region                = var.aws_region
  vpc_id                    = module.networking.vpc_id
  github_frontend_repo      = var.github_frontend_repo
  frontend_bucket_arn       = module.storage.frontend_bucket_arn
  frontend_distribution_arn = module.cdn.frontend_distribution_arn
  media_bucket_arn          = module.storage.media_bucket_arn
  db_master_username        = var.db_master_username
  db_master_password        = var.db_master_password
  smtp_username             = var.smtp_username
  smtp_password             = var.smtp_password
  sslcommerz_store_id       = var.sslcommerz_store_id
  sslcommerz_store_password = var.sslcommerz_store_password
  
}
module "database" {
  source = "../../modules/database"

  project_name          = var.project_name
  environment           = var.environment
  private_subnet_ids    = module.networking.private_subnet_ids
  rds_security_group_id = module.security.rds_security_group_id
  db_master_password    = var.db_master_password
  db_master_username    = var.db_master_username
}

module "compute" {
  source = "../../modules/compute"

  project_name              = var.project_name
  environment               = var.environment
  public_subnet_id          = module.networking.public_subnet_id
  k3s_security_group_id     = module.security.k3s_security_group_id
  ec2_instance_profile_name = module.security.ec2_instance_profile_name
  gitops_repo_url           = var.gitops_repo_url
  gitops_path               = var.gitops_path
  depends_on = [module.database, module.security]
}
