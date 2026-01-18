# n8n実行用のサービスアカウント(SA)作成
resource "google_service_account" "n8n_sa" {
  account_id   = "n8n-runner"
  display_name = "Cloud Run n8n Service Account"
}

# シークレットへのアクセス権限をSAに付与
resource "google_secret_manager_secret_iam_member" "access_secrets" {
  for_each = {
    "db_pass"  = google_secret_manager_secret.db_password.id
    "n8n_pass" = google_secret_manager_secret.n8n_password.id
    "n8n_key"  = google_secret_manager_secret.n8n_enc_key.id
  }

  secret_id = each.value # Mapの値（ID）を使う
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.n8n_sa.email}"
}

# DBクライアント権限をSAに付与
resource "google_project_iam_member" "cloudsql_client" {
  project = local.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.n8n_sa.email}"
}
