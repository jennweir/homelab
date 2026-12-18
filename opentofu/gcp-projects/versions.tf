terraform { 
  backend "gcs" {
    bucket = "tf-state-${var.org_project_name}-${var.bucket_id}"
    prefix = "terraform/state/gcp-projects"
  }
  required_providers {
    google = {
      source = "hashicorp/google"
      version = "8.12.0"
    }
  }
  required_version = ">= 1.9.0, < 2.0.0"
}
