module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"
  name    = "${var.project}-${var.environment}-vpc"
  cidr    = var.vpc_cidr
  azs             = ["${var.region}a", "${var.region}b"]
  private_subnets = var.private_subnets
  public_subnets  = var.public_subnets
  enable_nat_gateway   = true
  single_nat_gateway   = var.environment == "dev" ? true : false
  enable_dns_hostnames = true
  enable_dns_support   = true
  public_subnet_tags = {
    "kubernetes.io/role/elb"                                  = 1
    "kubernetes.io/cluster/${var.project}-${var.environment}" = "shared"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb"                         = 1
    "kubernetes.io/cluster/${var.project}-${var.environment}" = "shared"
  }
  tags = { Project = var.project, Environment = var.environment, ManagedBy = "terraform" }
}
