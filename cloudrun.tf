resource "google_cloud_run_v2_service" "n8n" {
  name                = "n8n-service"
  location            = local.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false

  template {
    # 作成したサービスアカウントを指定
    service_account = google_service_account.n8n_sa.email

    vpc_access {
      network_interfaces {
        network    = google_compute_network.vpc.name
        subnetwork = google_compute_subnetwork.subnet.name
      }

      # Cloud SQL(プライベートIP)へはVPC経由、RSS/Slackへは直接アクセスになります。
      egress = "PRIVATE_RANGES_ONLY"
    }

    containers {
      image = "n8nio/n8n:2.6.3"
      resources {
        limits = {
          cpu    = "1000m"
          memory = "1Gi"
        }
      }
      ports {
        container_port = 5678
      }
      # timezone
      env {
        name  = "GENERIC_TIMEZONE"
        value = "Asia/Tokyo"
      }
      env {
        name  = "TZ"
        value = "Asia/Tokyo"
      }

      # DB接続設定
      env {
        name  = "DB_TYPE"
        value = "postgresdb"
      }
      env {
        name  = "DB_POSTGRESDB_HOST"
        value = google_sql_database_instance.postgres.private_ip_address
      }
      env {
        name  = "DB_POSTGRESDB_PORT"
        value = "5432"
      }
      env {
        name  = "DB_POSTGRESDB_DATABASE"
        value = google_sql_database.n8n_database.name
      }
      env {
        name  = "DB_POSTGRESDB_USER"
        value = google_sql_user.users.name
      }
      env {
        name = "DB_POSTGRESDB_PASSWORD"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.db_password.secret_id
            version = "latest"
          }
        }
      }

      # Basic認証 & 暗号化キー
      env {
        name  = "N8N_BASIC_AUTH_ACTIVE"
        value = "true"
      }
      env {
        name  = "N8N_BASIC_AUTH_USER"
        value = local.n8n_user
      }
      env {
        name = "N8N_BASIC_AUTH_PASSWORD"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.n8n_password.secret_id
            version = "latest"
          }
        }
      }
      env {
        name = "N8N_ENCRYPTION_KEY"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.n8n_enc_key.secret_id
            version = "latest"
          }
        }
      }
      env {
        name  = "WEBHOOK_URL"
        value = "https://${local.domain_name}"
      }
    }
  }
  # IAMの権限付与が終わってからデプロイするように依存関係を明示
  depends_on = [google_secret_manager_secret_iam_member.access_secrets]
}

resource "google_cloud_run_service_iam_member" "noauth" {
  location = google_cloud_run_v2_service.n8n.location
  service  = google_cloud_run_v2_service.n8n.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

resource "google_cloud_run_domain_mapping" "custom_domain" {
  location = local.region
  name     = local.domain_name
  metadata {
    namespace = local.project_id
  }
  spec {
    route_name = google_cloud_run_v2_service.n8n.name
  }
}

# アウトプット
output "dns_records" {
  description = "DNS設定用情報"
  value       = google_cloud_run_domain_mapping.custom_domain.status
}
