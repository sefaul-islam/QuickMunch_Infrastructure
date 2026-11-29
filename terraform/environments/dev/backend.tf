terraform {
  backend "s3" {
    bucket       = "quickmunch-tfstate-176972295872"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}