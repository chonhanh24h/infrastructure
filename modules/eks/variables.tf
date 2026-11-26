variable "project" { type = string }
variable "environment" { type = string }
variable "cluster_version" {
  type    = string
  default = "1.36"
}
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "node_instance_type" {
  type    = string
  default = "t3.medium"
}
variable "node_min_size" {
  type    = number
  default = 1
}
variable "node_max_size" {
  type    = number
  default = 3
}
variable "node_desired_size" {
  type    = number
  default = 2
}

variable "enable_spot_node_group" {
  type        = bool
  default     = false
  description = "Add an optional SPOT managed node group (cost saving, dev only)"
}
variable "spot_instance_types" {
  type    = list(string)
  default = ["t3.large", "t3a.large", "m5.large"]
}
variable "spot_desired_size" {
  type    = number
  default = 0
}
variable "spot_max_size" {
  type    = number
  default = 3
}
