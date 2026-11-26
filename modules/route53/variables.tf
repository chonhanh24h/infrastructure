variable "project" {
  type        = string
  description = "Project name"
}

variable "environment" {
  type        = string
  description = "Environment name (e.g. dev, prod)"
}

variable "domain_name" {
  type        = string
  description = "Base domain name"
}

variable "single_alb" {
  type        = bool
  default     = false
  description = "If true, route all records to 1 shared ALB (for dev). If false, split into public and internal ALBs (for prod)."
}
