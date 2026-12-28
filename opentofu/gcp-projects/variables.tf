variable "org_domain" {
  description = "GCP organization domain."
  type        = string
}

variable "billing_name" {
  description = "GCP billing account display name."
  type        = string
}

variable "org_project_id" {
  description = "Project ID suffix."
  type        = string
}

variable "org_project_name" {
  description = "Project name."
  type        = string
}

variable "okd_project_id" {
  description = "Project ID suffix."
  type        = string
}

variable "okd_project_name" {
  description = "Project name."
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

variable "billing_id" {
  description = "GCP billing account ID."
  type        = string
}

variable "bucket_id" {
  description = "Suffix for the org Terraform state bucket name."
  type        = string
}

variable "user1" {
  description = "User email."
  type        = string
}

variable "user2" {
  description = "User email."
  type        = string
}

variable "user3" {
  description = "User email."
  type        = string
}

variable "user4" {
  description = "User email."
  type        = string
}
