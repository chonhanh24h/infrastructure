data "aws_route53_zone" "main" {
  name         = var.domain_name
  private_zone = false
}

data "aws_lb" "web" {
  tags = {
    "ingress.k8s.aws/stack" = "${var.project}-${var.environment}/web-chonhanh24h-${var.environment}"
  }
}

data "aws_lb" "api" {
  tags = {
    "ingress.k8s.aws/stack" = "${var.project}-${var.environment}/api-gateway-${var.environment}"
  }
}

data "aws_lb" "grafana" {
  tags = {
    "ingress.k8s.aws/stack" = "monitoring/kube-prometheus-stack-grafana"
  }
}

data "aws_lb" "argocd" {
  tags = {
    "ingress.k8s.aws/stack" = "argocd/argocd-server"
  }
}

resource "aws_route53_record" "web" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.domain_name
  type    = "A"
  alias {
    name                   = data.aws_lb.web.dns_name
    zone_id                = data.aws_lb.web.zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "www" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "www.${var.domain_name}"
  type    = "A"
  alias {
    name                   = data.aws_lb.web.dns_name
    zone_id                = data.aws_lb.web.zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "api" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "api.${var.domain_name}"
  type    = "A"
  alias {
    name                   = data.aws_lb.api.dns_name
    zone_id                = data.aws_lb.api.zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "grafana" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "grafana.${var.domain_name}"
  type    = "A"
  alias {
    name                   = data.aws_lb.grafana.dns_name
    zone_id                = data.aws_lb.grafana.zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "argocd" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "argocd.${var.domain_name}"
  type    = "A"
  alias {
    name                   = data.aws_lb.argocd.dns_name
    zone_id                = data.aws_lb.argocd.zone_id
    evaluate_target_health = false
  }
}
