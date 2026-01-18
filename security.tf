# ==========================================
# パスワードの自動生成
# ==========================================
resource "random_password" "db_password" {
  length  = 18
  special = false
}

resource "random_password" "n8n_password" {
  length  = 16
  special = false
}

resource "random_password" "n8n_enc_key" {
  length  = 24
  special = true
}

# ==========================================
# Secret Managerへの登録
# ==========================================
# 1. DBパスワード
resource "google_secret_manager_secret" "db_password" {
  secret_id = "n8n-db-password"
  replication {
    auto {}
  }
  depends_on = [google_project_service.enabled_apis]
}
resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = random_password.db_password.result
}

# 2. n8nログインパスワード
resource "google_secret_manager_secret" "n8n_password" {
  secret_id = "n8n-user-password"
  replication {
    auto {}
  }
  depends_on = [google_project_service.enabled_apis]
}
resource "google_secret_manager_secret_version" "n8n_password" {
  secret      = google_secret_manager_secret.n8n_password.id
  secret_data = random_password.n8n_password.result
}

# 3. n8n暗号化キー
resource "google_secret_manager_secret" "n8n_enc_key" {
  secret_id = "n8n-encryption-key"
  replication {
    auto {}
  }
  depends_on = [google_project_service.enabled_apis]
}
resource "google_secret_manager_secret_version" "n8n_enc_key" {
  secret      = google_secret_manager_secret.n8n_enc_key.id
  secret_data = random_password.n8n_enc_key.result
}
