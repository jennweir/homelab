data "google_project" "wif_oidc_public" {
  project_id = var.wif_oidc_public_project_id
}

data "google_iam_workload_identity_pool" "okd_pool" {
  project = data.google_project.wif_oidc_public.project_id
  workload_identity_pool_id = var.okd_wif_pool
}

# cert-manager ---------------------------------------------------------------------------
resource "google_service_account_iam_member" "cert_manager_wif_binding" {
    service_account_id = "projects/${data.google_project.okd.project_id}/serviceAccounts/${google_service_account.dns_solver_okd.email}"
    role               = "roles/iam.workloadIdentityUser"
    member             = "principal://iam.googleapis.com/projects/${data.google_project.wif_oidc_public.number}/locations/global/workloadIdentityPools/${data.google_iam_workload_identity_pool.okd_pool.workload_identity_pool_id}/subject/system:serviceaccount:cert-manager:cert-manager"
}
