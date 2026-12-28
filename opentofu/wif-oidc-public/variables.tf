variable "bucket_id" {
  description = "Suffix for the org Terraform state bucket name."
  type        = string
}

variable "wif_oidc_public_project_id" {
  description = "Project ID suffix."
  type        = string
}

variable "wif_oidc_public_project_name" {
  description = "Project name."
  type        = string
}

variable "okd_wif_oidc_issuer_bucket" {
  description = "OIDC issuer endpoint bucket for OKD cluster."
  type        = string
}

variable "okd_wif_pool" {
  description = "OKD workload identity federation pool."
  type        = string
}

variable "okd_wif_provider" {
  description = "OKD workload identity federation provider."
  type        = string
}
