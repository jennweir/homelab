data "google_organization" "org" {
  domain = "${var.org_domain}"
}

data "google_billing_account" "billing" {
  display_name = "${var.billing_name}"
}

resource "google_project" "org" {
  name                = "${var.org_project_name}"
  project_id          = "${var.org_project_id}"
  org_id              = data.google_organization.org.org_id
  billing_account     = data.google_billing_account.billing.id
  auto_create_network = false
}

resource "google_organization_iam_member" "orgpolicy_admin" {
  for_each = toset([var.user1])

  org_id = data.google_organization.org.org_id
  role = "roles/orgpolicy.policyAdmin"
  member = "user:${each.value}"
}

resource "google_storage_bucket" "org_tf_bucket" {
  name          = "tf-state-${resource.google_project.org.name}-${var.bucket_id}"
  location      = "us-central1"
  project       = resource.google_project.org.project_id
  force_destroy = false

  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true
}

# Readonly Access ----------------------------------------------------
resource "google_project_iam_member" "project_browser_org" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.org.project_id
  role    = "roles/browser"
  member  = "user:${each.value}"
}

resource "google_project_iam_member" "storage_viewer_org" {
  for_each = toset([var.user1, var.user2, var.user3])

  project = google_project.org.project_id
  role    = "roles/storage.bucketViewer"
  member  = "user:${each.value}"
}
