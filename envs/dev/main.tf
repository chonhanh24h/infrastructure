terraform {
  required_version = ">= 1.6"
  required_providers { aws = { source = "hashicorp/aws", version = "~> 5.0" } }
  backend "s3" {
    bucket         = "chonhanh24h-terraform-state-v2"
    key            = "dev/terraform.tfstate"
    region         = "ap-southeast-2"
    dynamodb_table = "chonhanh24h-terraform-lock-dev"
    encrypt        = true
  }
}
provider "aws" {
  region = var.region
  default_tags { tags = { Project = var.project, Environment = var.environment, ManagedBy = "terraform" } }
}
module "vpc" {
  source          = "../../modules/vpc"
  project         = var.project
  environment     = var.environment
  region          = var.region
  vpc_cidr        = var.vpc_cidr
  private_subnets = var.private_subnets
  public_subnets  = var.public_subnets
}
module "eks" {
  source             = "../../modules/eks"
  project            = var.project
  environment        = var.environment
  cluster_version    = var.eks_cluster_version
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  node_instance_type = var.node_instance_type
  node_min_size      = var.node_min_size
  node_max_size      = var.node_max_size
  node_desired_size  = var.node_desired_size
}
module "ecr" {
  source      = "../../modules/ecr"
  project     = var.project
  environment = var.environment
}
module "s3" {
  source      = "../../modules/s3"
  project     = var.project
  environment = var.environment
  domain_name = var.domain_name
}
module "iam" {
  source            = "../../modules/iam"
  project           = var.project
  environment       = var.environment
  region            = var.region
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider     = module.eks.oidc_provider
  app_namespace     = "chonhanh24h-dev"
  github_org        = var.github_org
}
module "acm" {
  source      = "../../modules/acm"
  project     = var.project
  environment = var.environment
  domain_name = var.domain_name
}

# Ban đầu sẽ comment phần route53 này tránh lỗi vì chưa có setup và config domain
# Sau khi triển khai toàn bộ các phần trên xong 
# thì giờ sẽ bỏ comment ra và chạy terraform apply để triển khai thêm phần route53 này để đỡ phải làm thủ công
module "route53" {
  source      = "../../modules/route53"
  project     = var.project
  environment = var.environment
  domain_name = var.domain_name
}

output "cluster_name" { value = module.eks.cluster_name }
output "ecr_repository_urls" { value = module.ecr.repository_urls }
output "post_images_bucket" { value = module.s3.post_images_bucket }
output "certificate_arn" { value = module.acm.certificate_arn }
output "alb_controller_role_arn" { value = module.iam.alb_controller_role_arn }
output "post_service_role_arn" { value = module.iam.post_service_role_arn }
output "notification_service_role_arn" { value = module.iam.notification_service_role_arn }
output "auth_service_role_arn" { value = module.iam.auth_service_role_arn }
output "user_service_role_arn" { value = module.iam.user_service_role_arn }
output "core_service_role_arn" { value = module.iam.core_service_role_arn }
output "github_actions_ecr_push_role_arn" { value = module.iam.github_actions_ecr_push_role_arn }



