resource "google_storage_bucket" "okd_wif_oidc_issuer" {
  project = data.google_project.wif_oidc_public.project_id
  name = "${var.okd_wif_oidc_issuer_bucket}"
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

resource "google_iam_workload_identity_pool" "okd_pool" {
  project                   = data.google_project.wif_oidc_public.project_id
  workload_identity_pool_id = "${var.okd_wif_pool}"
  display_name              = "OKD wif pool"
  description               = "Kubernetes cluster workload identity pool for workload identity federation"
}

resource "google_iam_workload_identity_pool_provider" "okd_provider" {
  project = data.google_project.wif_oidc_public.project_id
  display_name                       = "${var.okd_wif_provider}"
  description                        = "OKD Workload Identity Federation Provider"
  workload_identity_pool_id          = google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = "${var.okd_wif_provider}"
  attribute_mapping = {
      "google.subject" = "assertion.sub"
  }
  oidc {
      issuer_uri        = "https://storage.googleapis.com/${var.okd_wif_oidc_issuer_bucket}"
      allowed_audiences = [
          "//iam.googleapis.com/projects/${data.google_project.wif_oidc_public.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id}/providers/${var.okd_wif_provider}", 
      ]
  }
}
