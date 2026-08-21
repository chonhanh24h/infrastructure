variable "project"           { type = string }
variable "environment"       { type = string }
variable "region"            { type = string }
variable "oidc_provider_arn" { type = string }
variable "oidc_provider"     { type = string }
variable "app_namespace"     { 
  type = string
  default = "chonhanh24h" 
}
variable "github_org" {
  type        = string
  description = "GitHub organisation (or user) that owns the service repositories."
}
