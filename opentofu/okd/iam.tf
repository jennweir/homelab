# cert-manager ---------------------------------------------------------------------------
resource "google_service_account" "dns_solver_okd" {
    account_id   = var.dns_solver_okd
    display_name = "OKD dns01 Solver SA"
    project      = data.google_project.okd.project_id
}

resource "google_project_iam_custom_role" "dns_solver_role_okd" {
    role_id     = var.dns_solver_role_okd
    title       = "OKD dns01 Solver SA"
    description = "Least privilege role for cert-manager to manage Cloud DNS"
    project     = data.google_project.okd.project_id
    permissions = [
        "dns.resourceRecordSets.create",
        "dns.resourceRecordSets.delete",
        "dns.resourceRecordSets.get",
        "dns.resourceRecordSets.list",
        "dns.resourceRecordSets.update",
        "dns.changes.create",
        "dns.changes.get",
        "dns.changes.list",
        "dns.managedZones.list",
    ]
}

resource "google_project_iam_member" "dns_solver_rolebinding_okd" {
    project = data.google_project.okd.project_id
    role    = "projects/${data.google_project.okd.project_id}/roles/${google_project_iam_custom_role.dns_solver_role_okd.role_id}"
    member  = "serviceAccount:${google_service_account.dns_solver_okd.email}"
}

# argocd gitops --------------------------------------------------------------------------\
resource "google_service_account" "argocd_platform_okd" {
    account_id   = var.argocd_platform_okd
    display_name = "OKD ArgoCD Platform SA"
    project      = data.google_project.okd.project_id
}

resource "google_service_account" "argocd_tenancy_okd" {
    account_id   = var.argocd_tenancy_okd
    display_name = "OKD ArgoCD Tenancy SA"
    project      = data.google_project.okd.project_id
}
