# Enable APIs -------------------------------------------------------------
resource "google_project_service" "serviceusage_wif_oidc" {
  project            = google_project.wif_oidc_public.project_id
  service            = "serviceusage.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "cloudresourcemanager_wif_oidc" {
  project = google_project.wif_oidc_public.project_id
  service = "cloudresourcemanager.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iam_wif_oidc" {
  project = google_project.wif_oidc_public.project_id
  service = "iam.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "orgpolicy_wif_oidc" {
  project = google_project.wif_oidc_public.project_id
  service = "orgpolicy.googleapis.com"
  disable_on_destroy = false
}

# GCP Project -------------------------------------------------------------
resource "google_project" "wif_oidc_public" {
  name                = var.wif_oidc_public_project_name
  project_id          = var.wif_oidc_public_project_id
  org_id              = data.google_organization.org.org_id
  billing_account     = data.google_billing_account.billing.id
  auto_create_network = false
}

# Readonly Access ---------------------------------------------------------
resource "google_project_iam_member" "storage_viewer_wif_oidc" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.wif_oidc_public.project_id
  role    = "roles/storage.bucketViewer"
  member  = "user:${each.value}"
}

# Admin Access ------------------------------------------------------------
resource "google_project_iam_member" "storage_admin_wif_oidc" {
  for_each = toset([var.user1])

  project = google_project.wif_oidc_public.project_id
  role    = "roles/storage.admin"
  member  = "user:${each.value}"
}
