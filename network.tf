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

# VPCコネクタ (Cloud Run用)
resource "google_vpc_access_connector" "connector" {
  name          = "n8n-connector"
  region        = local.region
  ip_cidr_range = "10.8.0.0/28"
  network       = google_compute_network.vpc.name
  machine_type  = "e2-micro" # 最も安いマシンタイプ
  min_instances = 2          # 最小構成台数 (仕様上2が最小です)
  max_instances = 3          # 最大台数 (エラー解消に必須。コスト優先なら3程度でOK)
  depends_on    = [google_project_service.enabled_apis]
}
