resource "random_id" "db_suffix" {
  byte_length = 4
}

resource "google_sql_database_instance" "postgres" {
  name                = "n8n-db-instance-${random_id.db_suffix.hex}"
  database_version    = "POSTGRES_17"
  region              = local.region
  deletion_protection = false

  settings {
    tier    = "db-f1-micro"
    edition = "ENTERPRISE"

    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.vpc.id
    }
  }
  depends_on = [google_service_networking_connection.private_vpc_connection]
}

resource "google_sql_database" "n8n_database" {
  name     = "n8n"
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_database" "rss_database" {
  name     = "rss"
  instance = google_sql_database_instance.postgres.name
}

resource "google_sql_user" "users" {
  name     = "n8nadmin"
  instance = google_sql_database_instance.postgres.name
  password = random_password.db_password.result
}
