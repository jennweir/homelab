resource "google_iam_workload_identity_pool" "okd_pool" {
  project                   = data.google_project.okd.project_id
  workload_identity_pool_id = var.okd_wif_pool
  display_name              = "OKD wif pool"
  description               = "Kubernetes cluster workload identity pool for workload identity federation"
}

resource "google_iam_workload_identity_pool_provider" "okd_provider" {
  project                            = data.google_project.okd.project_id
  display_name                       = var.okd_wif_provider
  description                        = "OKD Workload Identity Federation Provider"
  workload_identity_pool_id          = google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = var.okd_wif_provider
  attribute_mapping = {
    "google.subject" = "assertion.sub"
  }
  oidc {
    issuer_uri = "https://storage.googleapis.com/${var.okd_wif_oidc_issuer_bucket}"
    allowed_audiences = [
      "//iam.googleapis.com/projects/${data.google_project.okd.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id}/providers/${var.okd_wif_provider}",
    ]
  }
}

# cert-manager ---------------------------------------------------------------------------
resource "google_service_account_iam_member" "cert_manager_wif_binding" {
  service_account_id = "projects/${data.google_project.okd.project_id}/serviceAccounts/${google_service_account.dns_solver_okd.email}"
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/projects/${data.google_project.okd.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id}/subject/system:serviceaccount:cert-manager:cert-manager"
}

# argocd gitops --------------------------------------------------------------------------
resource "google_service_account_iam_member" "argocd_platform_wif_binding" {
  service_account_id = "projects/${data.google_project.okd.project_id}/serviceAccounts/${google_service_account.argocd_platform_okd.email}"
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/projects/${data.google_project.okd.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id}/subject/system:serviceaccount:argocd-platform:argocd-repo-server"
}

resource "google_service_account_iam_member" "argocd_tenancy_wif_binding" {
  service_account_id = "projects/${data.google_project.okd.project_id}/serviceAccounts/${google_service_account.argocd_tenancy_okd.email}"
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/projects/${data.google_project.okd.number}/locations/global/workloadIdentityPools/${google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id}/subject/system:serviceaccount:argocd-tenancy:argocd-repo-server"
}
