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

variable "bucket_id" {
  description = "Suffix for the org Terraform state bucket name."
  type        = string
}

variable "okd_dns_name" {
  description = "DNS name for the OKD managed zone."
  type        = string
}
