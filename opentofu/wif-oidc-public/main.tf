data "google_project" "wif_oidc_public" {
  project_id = "${var.wif_oidc_public_project_id}"
}

resource "google_storage_bucket" "wif_oidc_tf_bucket" {
  name          = "tf-state-${var.wif_oidc_public_project_name}-${var.bucket_id}"
  location      = "us-central1"
  project       = data.google_project.wif_oidc_public.project_id
  force_destroy = false

  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true
}
