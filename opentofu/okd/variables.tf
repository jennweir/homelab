variable "okd_project_id" {
  description = "Project ID suffix."
  type        = string
}

variable "okd_project_name" {
  description = "Project name."
  type        = string
}

variable "bucket_id" {
  description = "Suffix for the org Terraform state bucket name."
  type        = string
}

variable "okd_dns_name" {
  description = "DNS name for the OKD managed zone."
  type        = string
}

variable "wif_oidc_public_project_id" {
  description = "Project ID suffix."
  type        = string
}

variable "okd_wif_pool" {
  description = "OKD workload identity federation pool."
  type        = string
}

variable "dns_solver_okd" {
  description = "DNS solver OKD service account name."
  type        = string
}

variable "dns_solver_role_okd" {
  description = "DNS solver OKD role."
  type        = string
}
