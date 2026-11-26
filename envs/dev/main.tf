terraform {
  required_version = ">= 1.6"
  required_providers { aws = { source = "hashicorp/aws", version = "~> 5.0" } }
  backend "s3" {
    bucket         = "chonhanh24h-terraform-state-v3"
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

  enable_spot_node_group = var.enable_spot_node_group
}

# Cost guardrail: email alerts at 80% actual and 100% forecast of the monthly budget
resource "aws_budgets_budget" "monthly" {
  count        = var.budget_email == "" ? 0 : 1
  name         = "${var.project}-${var.environment}-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_email]
  }
  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_email]
  }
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

# Ban đầu giữ comment route53 này để tránh lỗi ALB chưa tồn tại khi khởi tạo hạ tầng.
# Sau khi cài đặt AWS LB Controller và deploy các Ingress (với group.name: chonhanh24h-dev)
# thì mở comment ra và chạy terraform apply:
module "route53" {
  source      = "../../modules/route53"
  project     = var.project
  environment = var.environment
  domain_name = var.domain_name
  single_alb  = true # 1 ALB dùng chung cho cả Web, API, Grafana, ArgoCD trên dev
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



