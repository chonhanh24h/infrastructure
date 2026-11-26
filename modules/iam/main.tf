data "aws_caller_identity" "current" {}

# ── ALB Controller IRSA ──
data "aws_iam_policy_document" "alb_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:kube-system:aws-load-balancer-controller"]
    }
  }
}
resource "aws_iam_role" "alb_controller" {
  name               = "${var.project}-${var.environment}-alb-controller"
  assume_role_policy = data.aws_iam_policy_document.alb_assume.json
}
resource "aws_iam_policy" "alb_controller" {
  name   = "${var.project}-${var.environment}-alb-controller-policy"
  policy = file("${path.module}/policies/aws-load-balancer-controller.json")
}
resource "aws_iam_role_policy_attachment" "alb_controller" {
  role       = aws_iam_role.alb_controller.name
  policy_arn = aws_iam_policy.alb_controller.arn
}

# ── post-service IRSA → S3 ──
data "aws_iam_policy_document" "post_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${var.app_namespace}:post-service"]
    }
  }
}
resource "aws_iam_role" "post_service" {
  name               = "${var.project}-${var.environment}-post-service"
  assume_role_policy = data.aws_iam_policy_document.post_assume.json
}
data "aws_iam_policy_document" "post_s3" {
  statement {
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject", "s3:ListBucket"]
    resources = ["arn:aws:s3:::${var.project}-${var.environment}-post-images-v3", "arn:aws:s3:::${var.project}-${var.environment}-post-images-v3*"]
  }
}
resource "aws_iam_policy" "post_s3" {
  name   = "${var.project}-${var.environment}-post-s3"
  policy = data.aws_iam_policy_document.post_s3.json
}
resource "aws_iam_role_policy_attachment" "post_s3" {
  role       = aws_iam_role.post_service.name
  policy_arn = aws_iam_policy.post_s3.arn
}

# ── notification-service IRSA → SES ──
data "aws_iam_policy_document" "notif_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${var.app_namespace}:notification-service"]
    }
  }
}
resource "aws_iam_role" "notification_service" {
  name               = "${var.project}-${var.environment}-notification-service"
  assume_role_policy = data.aws_iam_policy_document.notif_assume.json
}
data "aws_iam_policy_document" "notif_ses" {
  statement {
    effect    = "Allow"
    actions   = ["ses:SendEmail", "ses:SendRawEmail"]
    resources = ["arn:aws:ses:${var.region}:${data.aws_caller_identity.current.account_id}:identity*"]
  }
}
resource "aws_iam_policy" "notif_ses" {
  name   = "${var.project}-${var.environment}-notification-ses"
  policy = data.aws_iam_policy_document.notif_ses.json
}
resource "aws_iam_role_policy_attachment" "notif_ses" {
  role       = aws_iam_role.notification_service.name
  policy_arn = aws_iam_policy.notif_ses.arn
}

# ── Loki IRSA → S3 ──
data "aws_iam_policy_document" "loki_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:monitoring:loki"]
    }
  }
}
resource "aws_iam_role" "loki" {
  name               = "${var.project}-${var.environment}-loki"
  assume_role_policy = data.aws_iam_policy_document.loki_assume.json
}
data "aws_iam_policy_document" "loki_s3" {
  statement {
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:GetObject", "s3:DeleteObject", "s3:ListBucket"]
    resources = ["arn:aws:s3:::${var.project}-${var.environment}-loki-logs", "arn:aws:s3:::${var.project}-${var.environment}-loki-logs*"]
  }
}
resource "aws_iam_policy" "loki_s3" {
  name   = "${var.project}-${var.environment}-loki-s3"
  policy = data.aws_iam_policy_document.loki_s3.json
}
resource "aws_iam_role_policy_attachment" "loki_s3" {
  role       = aws_iam_role.loki.name
  policy_arn = aws_iam_policy.loki_s3.arn
}

# -- auth-service IRSA -> Secrets Manager --
data "aws_iam_policy_document" "auth_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${var.app_namespace}:auth-service"]
    }
  }
}
resource "aws_iam_role" "auth_service" {
  name               = "${var.project}-${var.environment}-auth-service"
  assume_role_policy = data.aws_iam_policy_document.auth_assume.json
}
data "aws_iam_policy_document" "auth_secrets" {
  statement {
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/${var.environment}/auth-service*"
    ]
  }
}
resource "aws_iam_policy" "auth_secrets" {
  name   = "${var.project}-${var.environment}-auth-secrets"
  policy = data.aws_iam_policy_document.auth_secrets.json
}
resource "aws_iam_role_policy_attachment" "auth_secrets" {
  role       = aws_iam_role.auth_service.name
  policy_arn = aws_iam_policy.auth_secrets.arn
}

# -- user-service IRSA -> Secrets Manager --
data "aws_iam_policy_document" "user_service_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${var.app_namespace}:user-service"]
    }
  }
}
resource "aws_iam_role" "user_service" {
  name               = "${var.project}-${var.environment}-user-service"
  assume_role_policy = data.aws_iam_policy_document.user_service_assume.json
}
data "aws_iam_policy_document" "user_service_secrets" {
  statement {
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/${var.environment}/user-service*"
    ]
  }
}
resource "aws_iam_policy" "user_service_secrets" {
  name   = "${var.project}-${var.environment}-user-service-secrets"
  policy = data.aws_iam_policy_document.user_service_secrets.json
}
resource "aws_iam_role_policy_attachment" "user_service_secrets" {
  role       = aws_iam_role.user_service.name
  policy_arn = aws_iam_policy.user_service_secrets.arn
}


# -- post-service: add Secrets Manager permission to existing IRSA role --
data "aws_iam_policy_document" "post_service_secrets" {
  statement {
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/${var.environment}/post-service*"
    ]
  }
}
resource "aws_iam_policy" "post_service_secrets" {
  name   = "${var.project}-${var.environment}-post-service-secrets"
  policy = data.aws_iam_policy_document.post_service_secrets.json
}
resource "aws_iam_role_policy_attachment" "post_service_secrets" {
  role       = aws_iam_role.post_service.name
  policy_arn = aws_iam_policy.post_service_secrets.arn
}


# -- core-service IRSA -> Secrets Manager --
data "aws_iam_policy_document" "core_service_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${var.app_namespace}:core-service"]
    }
  }
}
resource "aws_iam_role" "core_service" {
  name               = "${var.project}-${var.environment}-core-service"
  assume_role_policy = data.aws_iam_policy_document.core_service_assume.json
}
data "aws_iam_policy_document" "core_service_secrets" {
  statement {
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/${var.environment}/core-service*"
    ]
  }
}
resource "aws_iam_policy" "core_service_secrets" {
  name   = "${var.project}-${var.environment}-core-service-secrets"
  policy = data.aws_iam_policy_document.core_service_secrets.json
}
resource "aws_iam_role_policy_attachment" "core_service_secrets" {
  role       = aws_iam_role.core_service.name
  policy_arn = aws_iam_policy.core_service_secrets.arn
}

# -- api-gateway IRSA -> Secrets Manager --
data "aws_iam_policy_document" "api_gateway_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider}:sub"
      values   = ["system:serviceaccount:${var.app_namespace}:api-gateway"]
    }
  }
}
resource "aws_iam_role" "api_gateway" {
  name               = "${var.project}-${var.environment}-api-gateway"
  assume_role_policy = data.aws_iam_policy_document.api_gateway_assume.json
}
data "aws_iam_policy_document" "api_gateway_secrets" {
  statement {
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:${var.project}/${var.environment}/api-gateway*"
    ]
  }
}
resource "aws_iam_policy" "api_gateway_secrets" {
  name   = "${var.project}-${var.environment}-api-gateway-secrets"
  policy = data.aws_iam_policy_document.api_gateway_secrets.json
}
resource "aws_iam_role_policy_attachment" "api_gateway_secrets" {
  role       = aws_iam_role.api_gateway.name
  policy_arn = aws_iam_policy.api_gateway_secrets.arn
}

# ── GitHub Actions OIDC provider ──
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  # GitHub's OIDC thumbprint (stable – https://github.blog/changelog/2023-06-27-github-actions-oidc-thumbprints/)
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1",
  "1c58a3a8518e8759bf075b76b750d4f2df264fcd"]
}

# ── github-actions-ecr-push role ──
data "aws_iam_policy_document" "github_actions_assume" {
  statement {
    sid     = "GitHubOIDCTrust"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    # Allow any repo under the org; tighten to specific repos if desired.
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_org}*:*"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "github_actions_ecr_push" {
  name               = "github-actions-ecr-push"
  assume_role_policy = data.aws_iam_policy_document.github_actions_assume.json
  description        = "Assumed by GitHub Actions (OIDC) to push images to ECR."
}

data "aws_iam_policy_document" "github_actions_ecr" {
  statement {
    sid    = "ECRAuth"
    effect = "Allow"
    actions = [
      "ecr:GetAuthorizationToken",
    ]
    resources = ["*"]
  }
  statement {
    sid    = "ECRPush"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:CompleteLayerUpload",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]
    # Scope to all repositories in this project
    resources = [
      "arn:aws:ecr:${var.region}:${data.aws_caller_identity.current.account_id}:repository/${var.project}*"
    ]
  }
}

resource "aws_iam_policy" "github_actions_ecr" {
  name   = "github-actions-ecr-push-policy"
  policy = data.aws_iam_policy_document.github_actions_ecr.json
}

resource "aws_iam_role_policy_attachment" "github_actions_ecr" {
  role       = aws_iam_role.github_actions_ecr_push.name
  policy_arn = aws_iam_policy.github_actions_ecr.arn
}
