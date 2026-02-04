# APIの有効化
resource "google_project_service" "enabled_apis" {
  for_each = toset([
    "run.googleapis.com",
    "sqladmin.googleapis.com",
    "vpcaccess.googleapis.com",
    "servicenetworking.googleapis.com",
    "secretmanager.googleapis.com", # 追加
    "iam.googleapis.com"            # 追加
  ])
  service            = each.key
  disable_on_destroy = false
}

# VPCとサブネット
resource "google_compute_network" "vpc" {
  name                    = "n8n-vpc"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.enabled_apis]
}

resource "google_compute_subnetwork" "subnet" {
  name          = "n8n-subnet"
  ip_cidr_range = "10.0.82.0/24"
  region        = local.region
  network       = google_compute_network.vpc.id
}

# Cloud SQL用プライベート接続設定
resource "google_compute_global_address" "private_ip_range" {
  name          = "private-ip-range"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.vpc.id
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.vpc.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_range.name]
}
