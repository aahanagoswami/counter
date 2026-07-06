output "project_id" {
  description = "The GCP Project ID."
  value       = var.project_id
}

output "region" {
  description = "The GCP Region."
  value       = var.region
}

# --- Service Accounts ---
output "service_accounts" {
  description = "The emails of the service accounts mapped to agent roles."
  value = {
    orchestrator = google_service_account.orchestrator.email
    catalog      = google_service_account.catalog.email
    pricing      = google_service_account.pricing.email
    buyer_test   = google_service_account.buyer_test.email
  }
}

# --- Secrets ---
output "secrets" {
  description = "The IDs of the Secret Manager secrets created."
  value = {
    vector_db_api_key   = google_secret_manager_secret.vector_db_api_key.id
    a2a_signing_key     = google_secret_manager_secret.a2a_signing_key.id
    third_party_api_key = google_secret_manager_secret.third_party_api_key.id
  }
}

# --- Storage Buckets ---
output "storage_buckets" {
  description = "The names and URIs of the Cloud Storage buckets."
  value = {
    documents = {
      name = google_storage_bucket.documents.name
      uri  = "gs://${google_storage_bucket.documents.name}"
    }
    agent_cards = {
      name = google_storage_bucket.agent_cards.name
      uri  = "gs://${google_storage_bucket.agent_cards.name}"
    }
  }
}

# --- Vector Search ---
output "vertex_ai_vector_search" {
  description = "The Vertex AI Vector Search Index and Endpoint IDs (empty if using Pinecone)."
  value = var.use_pinecone ? {
    message = "Using external Pinecone. No Vertex AI Vector Search provisioned."
  } : {
    index_id    = google_vertex_ai_index.vector_index[0].id
    endpoint_id = google_vertex_ai_index_endpoint.vector_endpoint[0].id
  }
}

# --- GKE Cluster ---
output "gke_cluster" {
  description = "GKE Autopilot cluster connection details."
  value = var.enable_gke ? {
    name     = google_container_cluster.primary[0].name
    location = google_container_cluster.primary[0].location
    endpoint = google_container_cluster.primary[0].endpoint
  } : {
    name     = "GKE disabled (enable_gke = false)"
    location = ""
    endpoint = ""
  }
}

# --- Deploy Targets ---
output "artifact_registry_repo" {
  description = "The URL of the Artifact Registry repository for agent Docker images."
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.repo.name}"
}

output "cloud_run_gateway_url" {
  description = "The public URL of the Cloud Run Orchestrator Gateway service."
  value       = google_cloud_run_v2_service.orchestrator_gateway.uri
}

# --- Apigee ---
output "apigee_organization" {
  description = "The ID of the Apigee Organization (if enabled)."
  value       = var.enable_apigee ? google_apigee_organization.apigee[0].id : "Apigee was disabled."
}
