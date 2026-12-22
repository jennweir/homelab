resource "google_project" "okd" {
  name                = "${var.okd_project_name}"
  project_id          = "${var.okd_project_id}"
  org_id              = data.google_organization.org.org_id
  billing_account     = data.google_billing_account.billing.id
  auto_create_network = false
}

resource "google_storage_bucket" "okd-tf-bucket" {
  name          = "tf-state-${resource.google_project.okd.name}-${var.bucket_id}"
  location      = "us-central1"
  project       = resource.google_project.okd.project_id
  force_destroy = true

  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true
}

resource "google_project_iam_member" "project_okd_browser" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.okd.project_id
  role    = "roles/browser"
  member  = "user:${each.value}"
}

# Read-only Access ------------------------------------------------------------
resource "google_project_iam_member" "dns_viewer" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.okd.project_id
  role    = "roles/dns.viewer"
  member  = "user:${each.value}"
}

resource "google_project_iam_member" "storage_viewer" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.okd.project_id
  role    = "roles/storage.bucketViewer"
  member  = "user:${each.value}"
}

# Admin Access ------------------------------------------------------------
resource "google_project_iam_member" "storage_admin" {
  for_each = toset([var.user1])

  project = google_project.okd.project_id
  role    = "roles/storage.admin"
  member  = "user:${each.value}"
}
