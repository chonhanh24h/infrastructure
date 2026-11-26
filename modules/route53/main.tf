data "aws_route53_zone" "main" {
  name         = var.domain_name
  private_zone = false
}

# --------------------------------------------------------------------------------------------------
# Mode 1: DEV (1 Single Shared ALB for all services: Web, API, Grafana, ArgoCD)
# Ingress annotation: alb.ingress.kubernetes.io/group.name: "${var.project}-${var.environment}"
# --------------------------------------------------------------------------------------------------
data "aws_lb" "shared" {
  count = var.single_alb ? 1 : 0
  tags = {
    "ingress.k8s.aws/stack" = "${var.project}-${var.environment}"
  }
}

locals {
  shared_records = [
    var.domain_name,
    "www.${var.domain_name}",
    "api.${var.domain_name}",
    "grafana.${var.domain_name}",
    "argocd.${var.domain_name}"
  ]
}

resource "aws_route53_record" "shared" {
  for_each = var.single_alb ? toset(local.shared_records) : []

  zone_id = data.aws_route53_zone.main.zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = data.aws_lb.shared[0].dns_name
    zone_id                = data.aws_lb.shared[0].zone_id
    evaluate_target_health = false
  }
}

# --------------------------------------------------------------------------------------------------
# Mode 2: PROD (2 ALBs: Public for Web/API, Internal/Protected for Grafana/ArgoCD)
# Public Ingress group:   alb.ingress.kubernetes.io/group.name: "${var.project}-${var.environment}-public"
# Internal Ingress group: alb.ingress.kubernetes.io/group.name: "${var.project}-${var.environment}-internal"
# --------------------------------------------------------------------------------------------------
data "aws_lb" "public" {
  count = var.single_alb ? 0 : 1
  tags = {
    "ingress.k8s.aws/stack" = "${var.project}-${var.environment}-public"
  }
}

data "aws_lb" "internal" {
  count = var.single_alb ? 0 : 1
  tags = {
    "ingress.k8s.aws/stack" = "${var.project}-${var.environment}-internal"
  }
}

locals {
  prod_public_records = [
    var.domain_name,
    "www.${var.domain_name}",
    "api.${var.domain_name}"
  ]

  prod_internal_records = [
    "grafana.${var.domain_name}",
    "argocd.${var.domain_name}"
  ]
}

resource "aws_route53_record" "prod_public" {
  for_each = var.single_alb ? [] : toset(local.prod_public_records)

  zone_id = data.aws_route53_zone.main.zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = data.aws_lb.public[0].dns_name
    zone_id                = data.aws_lb.public[0].zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "prod_internal" {
  for_each = var.single_alb ? [] : toset(local.prod_internal_records)

  zone_id = data.aws_route53_zone.main.zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = data.aws_lb.internal[0].dns_name
    zone_id                = data.aws_lb.internal[0].zone_id
    evaluate_target_health = false
  }
}
