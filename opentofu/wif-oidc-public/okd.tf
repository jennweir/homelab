provider "google" {
  project               = var.wif_oidc_public_project_id
  billing_project       = var.wif_oidc_public_project_id
  user_project_override = true
}

resource "google_storage_bucket" "okd_wif_oidc_issuer" {
  project = data.google_project.wif_oidc_public.project_id
  name = var.okd_wif_oidc_issuer_bucket
  location = "US"
  force_destroy = false
  public_access_prevention = "inherited"
  uniform_bucket_level_access = true
}

resource "google_project_service" "orgpolicy" {
  project = data.google_project.wif_oidc_public.project_id
  service = "orgpolicy.googleapis.com"
  disable_on_destroy = false
}

resource "google_org_policy_policy" "allow_public_iam" {
  name   = "projects/${data.google_project.wif_oidc_public.project_id}/policies/iam.allowedPolicyMemberDomains"
  parent = "projects/${data.google_project.wif_oidc_public.project_id}"
  spec {
    rules {
      allow_all = "TRUE"
    }
  }
}

resource "google_storage_bucket_iam_member" "okd_oidc_issuer_public_access" {
  bucket = google_storage_bucket.okd_wif_oidc_issuer.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
  depends_on = [google_org_policy_policy.allow_public_iam]
}
