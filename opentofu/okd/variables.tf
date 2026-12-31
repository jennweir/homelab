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

variable "okd_wif_pool" {
  description = "OKD workload identity federation pool."
  type        = string
}

variable "okd_wif_provider" {
  description = "OKD workload identity federation provider."
  type        = string
}

variable "okd_wif_oidc_issuer_bucket" {
  description = "Public bucket hosting the OKD OIDC issuer endpoint."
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

variable "argocd_platform_okd" {
  description = "OKD ArgoCD Platform SA."
  type        = string
}

variable "argocd_tenancy_okd" {
  description = "OKD ArgoCD Tenancy SA."
  type        = string
}
