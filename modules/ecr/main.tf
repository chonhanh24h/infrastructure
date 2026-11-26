locals {
  services = ["api-gateway", "auth-service", "core-service", "post-service", "user-service", "notification-service", "web-chonhanh24h"]
}
resource "aws_ecr_repository" "services" {
  for_each             = toset(local.services)
  name                 = "${var.project}/${each.key}"
  image_tag_mutability = "MUTABLE"
  image_scanning_configuration { scan_on_push = var.environment == "prod" }
  tags = { Project = var.project, Environment = var.environment, Service = each.key }
}
resource "aws_ecr_lifecycle_policy" "services" {
  for_each   = aws_ecr_repository.services
  repository = each.value.name
  policy = jsonencode({ rules = [
    { rulePriority = 1, description = "Remove untagged after 1 day",
      selection    = { tagStatus = "untagged", countType = "sinceImagePushed", countUnit = "days", countNumber = 1 },
    action = { type = "expire" } },
    { rulePriority = 2, description = "Keep 10 tagged images (5 in non-prod)",
      selection    = { tagStatus = "tagged", tagPrefixList = ["v", "sha-"], countType = "imageCountMoreThan", countNumber = var.environment == "prod" ? 10 : 5 },
    action = { type = "expire" } }
  ] })
}
