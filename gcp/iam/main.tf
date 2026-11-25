# ---------- GKE Node Service Account ----------
resource "google_service_account" "gke_node" {
  account_id   = module.naming.names.gcp_sa_gke_node
  display_name = "VetCore GKE Node Service Account"
  description  = "Owner: ${var.owner}. Minimal IAM SA for manually created GKE system/app node pools."
}

resource "google_project_iam_member" "gke_node_roles" {
  for_each = local.gke_node_roles

  project = var.gcp_project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.gke_node.email}"
}

# ---------- ESO Service Account (Secret Manager Read) ----------
resource "google_service_account" "eso" {
  account_id   = module.naming.names.gcp_sa_eso
  display_name = "VetCore External Secrets Operator SA"
  description  = "Owner: ${var.owner}. Reads GCP Secret Manager entries via GKE Workload Identity."
}

resource "google_project_iam_member" "eso_secret_accessor" {
  project = var.gcp_project_id
  role    = "roles/secretmanager.secretAccessor"
  member  = "serviceAccount:${google_service_account.eso.email}"
}

resource "google_service_account_iam_member" "eso_workload_identity" {
  count = var.enable_workload_identity_bindings ? 1 : 0

  service_account_id = google_service_account.eso.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.gcp_project_id}.svc.id.goog[${var.eso_k8s_subject}]"
}

# ---------- Central Grafana Service Account (Cloud Monitoring Viewer) ----------
resource "google_service_account" "grafana" {
  account_id   = module.naming.names.gcp_sa_grafana
  display_name = "VetCore Central Grafana SA"
  description  = "Owner: ${var.owner}. Read-only Cloud Monitoring viewer for central Grafana on GKE system node."
}

resource "google_project_iam_member" "grafana_monitoring_viewer" {
  project = var.gcp_project_id
  role    = "roles/monitoring.viewer"
  member  = "serviceAccount:${google_service_account.grafana.email}"
}

resource "google_service_account_iam_member" "grafana_workload_identity" {
  count = var.enable_workload_identity_bindings ? 1 : 0

  service_account_id = google_service_account.grafana.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.gcp_project_id}.svc.id.goog[${var.grafana_k8s_subject}]"
}
