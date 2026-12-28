terraform { 
  backend "gcs" {
    bucket = "tf-state-${var.wif_oidc_public_project_name}-${var.bucket_id}"
    prefix = "terraform/state/wif-oidc-public"
  }
  required_providers {
    google = {
      source = "hashicorp/google"
      version = "8.12.0"
    }
  }
  required_version = ">= 1.9.0, < 2.0.0"
}
