data "google_project" "okd" {
  project_id = "${var.okd_project_id}"
}

resource "google_project_service" "cloud_dns" {
  project = data.google_project.okd.project_id
  service = "dns.googleapis.com"
  disable_on_destroy = false
}

resource "google_dns_managed_zone" "okd" {
  name        = "okd"
  project     = data.google_project.okd.project_id
  dns_name    = "${var.okd_dns_name}"
  description = "okd homelab dns"

  cloud_logging_config {
    enable_logging = true
  }

  dnssec_config {
    state = "on"
  }
}
