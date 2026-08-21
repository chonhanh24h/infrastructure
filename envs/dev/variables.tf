variable "project" { type = string }
variable "environment" { type = string }
variable "region" { type = string }
variable "domain_name" { type = string }
variable "vpc_cidr" { type = string }
variable "private_subnets" { type = list(string) }
variable "public_subnets" { type = list(string) }
variable "eks_cluster_version" { type = string }
variable "node_instance_type" { type = string }
variable "node_min_size" { type = number }
variable "node_max_size" { type = number }
variable "node_desired_size" { type = number }
variable "github_org" { type = string }


