resource "google_project" "okd" {
  name                = var.okd_project_name
  project_id          = var.okd_project_id
  org_id              = data.google_organization.org.org_id
  billing_account     = data.google_billing_account.billing.id
  auto_create_network = false
}

# Enable APIs ------------------------------------------------------------
resource "google_project_service" "serviceusage" {
  project            = google_project.okd.project_id
  service            = "serviceusage.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "sts" {
  project            = google_project.okd.project_id
  service            = "sts.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "secretmanager" {
  project            = google_project.okd.project_id
  service            = "secretmanager.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "cloudresourcemanager" {
  project = google_project.okd.project_id
  service = "cloudresourcemanager.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "iam" {
  project = google_project.okd.project_id
  service = "iam.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "cloudbilling" {
  project = google_project.okd.project_id
  service = "cloudbilling.googleapis.com"
  disable_on_destroy = false
}

# ------------------------------------------------------------------------
resource "google_storage_bucket" "okd_tf_bucket" {
  name          = "tf-state-${resource.google_project.okd.name}-${var.bucket_id}"
  location      = "us-central1"
  project       = resource.google_project.okd.project_id
  force_destroy = false

  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true
}

# Read-only Access ------------------------------------------------------------
resource "google_project_iam_member" "project_browser_okd" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.okd.project_id
  role    = "roles/browser"
  member  = "user:${each.value}"
}

resource "google_project_iam_member" "dns_viewer_okd" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.okd.project_id
  role    = "roles/dns.viewer"
  member  = "user:${each.value}"
}

resource "google_project_iam_member" "storage_viewer_okd" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.okd.project_id
  role    = "roles/storage.bucketViewer"
  member  = "user:${each.value}"
}

resource "google_project_iam_member" "secret_viewer_okd" {
  for_each = toset([var.user1])
  
  project = google_project.okd.project_id
  role = "roles/secretmanager.viewer"
  member = "user:${each.value}"
}

resource "google_project_iam_member" "wif_pool_viewer_okd" {
  for_each = toset([var.user1])
  
  project = var.wif_oidc_public_project_id
  role = "roles/iam.workloadIdentityPoolViewer"
  member = "user:${each.value}"
}

# Admin Access ------------------------------------------------------------
resource "google_project_iam_member" "storage_admin_okd" {
  for_each = toset([var.user1])

  project = google_project.okd.project_id
  role    = "roles/storage.admin"
  member  = "user:${each.value}"
}

resource "google_project_iam_member" "wif_pool_admin_okd" {
  for_each = toset([var.user1])

  project = google_project.okd.project_id
  role = "roles/iam.workloadIdentityPoolAdmin"
  member  = "user:${each.value}"
}
