data "aws_caller_identity" "current" {}

module "eks" {
  source                          = "terraform-aws-modules/eks/aws"
  version                         = "~> 20.0"
  cluster_name                    = "${var.project}-${var.environment}"
  cluster_version                 = var.cluster_version
  cluster_endpoint_public_access  = true
  cluster_endpoint_private_access = true
  vpc_id                          = var.vpc_id
  subnet_ids                      = var.private_subnet_ids
  enable_irsa                     = true
  # Cost: keep control-plane logs short-lived and minimal
  cluster_enabled_log_types              = ["audit"]
  cloudwatch_log_group_retention_in_days = 7
  cluster_addons = {
    coredns    = { most_recent = true }
    kube-proxy = { most_recent = true }
    vpc-cni = {
      most_recent = true
      # Prefix delegation: raises max pods per node (t3.small was capped at 11)
      configuration_values = jsonencode({
        env = {
          ENABLE_PREFIX_DELEGATION = "true"
          WARM_PREFIX_TARGET       = "1"
        }
      })
    }
    aws-ebs-csi-driver = {
      most_recent              = true,
      service_account_role_arn = aws_iam_role.ebs_csi.arn
    }
  }
  eks_managed_node_groups = merge(var.enable_spot_node_group ? {
    # Optional cheap capacity for stateless workloads (dev). Stateful pods stay on "main"
    # via nodeSelector role=worker (spot nodes are labelled role=spot).
    spot = {
      name           = "${var.project}-${var.environment}-spot"
      capacity_type  = "SPOT"
      instance_types = var.spot_instance_types
      min_size       = 0
      max_size       = var.spot_max_size
      desired_size   = var.spot_desired_size
      disk_size      = 30
      ami_type       = "AL2023_x86_64_STANDARD"
      cloudinit_pre_nodeadm = [{
        content_type = "application/node.eks.aws"
        content      = <<-EOT
          ---
          apiVersion: node.eks.aws/v1alpha1
          kind: NodeConfig
          spec:
            kubelet:
              config:
                maxPods: 110
        EOT
      }]
      labels = {
        role        = "spot"
        environment = var.environment
      }
    }
    } : {}, {
    main = {
      name           = "${var.project}-${var.environment}-main"
      instance_types = [var.node_instance_type]
      min_size       = var.node_min_size
      max_size       = var.node_max_size
      desired_size   = var.node_desired_size
      disk_size      = 30
      ami_type       = "AL2023_x86_64_STANDARD"
      # Required with prefix delegation so kubelet allows more than the default pod limit
      cloudinit_pre_nodeadm = [{
        content_type = "application/node.eks.aws"
        content      = <<-EOT
          ---
          apiVersion: node.eks.aws/v1alpha1
          kind: NodeConfig
          spec:
            kubelet:
              config:
                maxPods: 110
        EOT
      }]
      labels = {
        role        = "worker",
        environment = var.environment
      }
    }
  })
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
  access_entries = {
    devops = {
      principal_arn = data.aws_caller_identity.current.arn

      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }
}

data "aws_iam_policy_document" "ebs_csi_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [module.eks.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${module.eks.oidc_provider}:sub"
      values   = ["system:serviceaccount:kube-system:ebs-csi-controller-sa"]
    }
  }
}
resource "aws_iam_role" "ebs_csi" {
  name               = "${var.project}-${var.environment}-ebs-csi-role"
  assume_role_policy = data.aws_iam_policy_document.ebs_csi_assume.json
}
resource "aws_iam_role_policy_attachment" "ebs_csi" {
  role       = aws_iam_role.ebs_csi.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}