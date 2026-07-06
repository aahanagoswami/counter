terraform {
  required_version = ">= 1.3.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
  }
}

provider "google" {
  project                     = var.project_id
  region                      = var.region
  user_project_override       = true
  billing_project             = var.project_id
}

provider "google-beta" {
  project                     = var.project_id
  region                      = var.region
  user_project_override       = true
  billing_project             = var.project_id
}

data "google_project" "current" {
  project_id = var.project_id
}

# Used to generate unique bucket names to prevent global namespace collisions
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# ==============================================================================
# 1. PROJECT APIS
# ==============================================================================

# Equivalent gcloud commands:
# gcloud services enable \
#   serviceusage.googleapis.com \
#   cloudresourcemanager.googleapis.com \
#   iam.googleapis.com \
#   aiplatform.googleapis.com \
#   run.googleapis.com \
#   container.googleapis.com \
#   cloudbuild.googleapis.com \
#   artifactregistry.googleapis.com \
#   cloudtrace.googleapis.com \
#   logging.googleapis.com \
#   monitoring.googleapis.com \
#   secretmanager.googleapis.com \
#   billingbudgets.googleapis.com \
#   --project=PROJECT_ID

locals {
  apis = [
    "serviceusage.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "iam.googleapis.com",
    "aiplatform.googleapis.com",
    "run.googleapis.com",
    "container.googleapis.com",
    "cloudbuild.googleapis.com",
    "artifactregistry.googleapis.com",
    "cloudtrace.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "secretmanager.googleapis.com",
    "billingbudgets.googleapis.com",
    "pubsub.googleapis.com",
    "cloudfunctions.googleapis.com",
    "eventarc.googleapis.com"
  ]
}

resource "google_project_service" "enabled_apis" {
  for_each                   = toset(local.apis)
  project                    = var.project_id
  service                    = each.key
  disable_on_destroy         = false
  disable_dependent_services = false
}

# Optional Apigee APIs (Enabled based on toggle)
# Equivalent gcloud commands (if enabled):
# gcloud services enable apigee.googleapis.com apigeeconnect.googleapis.com --project=PROJECT_ID
locals {
  apigee_apis = var.enable_apigee ? [
    "apigee.googleapis.com",
    "apigeeconnect.googleapis.com"
  ] : []
}

resource "google_project_service" "apigee_apis" {
  for_each                   = toset(local.apigee_apis)
  project                    = var.project_id
  service                    = each.key
  disable_on_destroy         = false
  disable_dependent_services = false
}

# ==============================================================================
# 2. BILLING BUDGET & ALERTS
# ==============================================================================

# Equivalent gcloud commands:
# Note: Billing budgets are typically created via console or billing-specific commands.
# Using alpha/beta CLI tools:
# gcloud beta billing budgets create \
#   --billing-account=BILLING_ACCOUNT_ID \
#   --display-name="Counter Budget" \
#   --budget-amount=20USD \
#   --threshold-rule=percent=0.5,basis=current-spend \
#   --threshold-rule=percent=0.9,basis=current-spend \
#   --threshold-rule=percent=1.0,basis=current-spend \
#   --filter-projects=projects/PROJECT_ID

# Pub/Sub topic to receive budget notification events
resource "google_pubsub_topic" "budget_notifications" {
  name    = "budget-notifications"
  project = var.project_id
}

# The Billing Budget with threshold rules and Pub/Sub notification link
resource "google_billing_budget" "budget" {
  billing_account = var.billing_account
  display_name    = "Counter Budget"

  budget_filter {
    projects = ["projects/${data.google_project.current.number}"]
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = var.monthly_budget
    }
  }

  threshold_rules {
    threshold_percent = 0.5
    spend_basis       = "CURRENT_SPEND"
  }
  threshold_rules {
    threshold_percent = 0.9
    spend_basis       = "CURRENT_SPEND"
  }
  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "CURRENT_SPEND"
  }

  all_updates_rule {
    pubsub_topic = google_pubsub_topic.budget_notifications.id
  }
}

# Zip the Cloud Function source code
data "archive_file" "billing_detacher_zip" {
  type        = "zip"
  source_dir  = "${path.module}/billing_detacher"
  output_path = "${path.module}/billing_detacher.zip"
}

# Storage bucket to host Cloud Function zip archive
resource "google_storage_bucket" "function_bucket" {
  name                        = "counter-billing-function-${random_id.bucket_suffix.hex}"
  location                    = var.region
  project                     = var.project_id
  force_destroy               = true
  uniform_bucket_level_access = true
}

# Upload zipped function code to Cloud Storage
resource "google_storage_bucket_object" "function_zip" {
  name   = "billing_detacher-${data.archive_file.billing_detacher_zip.output_md5}.zip"
  bucket = google_storage_bucket.function_bucket.name
  source = data.archive_file.billing_detacher_zip.output_path
}

# Service Account for the Billing Detacher Cloud Function
resource "google_service_account" "billing_detacher" {
  account_id   = "counter-billing-detacher"
  display_name = "Counter Billing Detacher Agent"
  project      = var.project_id
}

# IAM Role on the Billing Account to allow unlinking
resource "google_billing_account_iam_member" "billing_user" {
  billing_account_id = var.billing_account
  role               = "roles/billing.user"
  member             = "serviceAccount:${google_service_account.billing_detacher.email}"
}

# IAM Role on the Project to manage billing associations
resource "google_project_iam_member" "billing_project_manager" {
  project = var.project_id
  role    = "roles/billing.projectManager"
  member  = "serviceAccount:${google_service_account.billing_detacher.email}"
}

# Eventarc trigger needs event receiver role on the project
resource "google_project_iam_member" "billing_detacher_eventarc_receiver" {
  project = var.project_id
  role    = "roles/eventarc.eventReceiver"
  member  = "serviceAccount:${google_service_account.billing_detacher.email}"
}

# Allow trigger to invoke Cloud Run (behind Cloud Functions v2)
resource "google_project_iam_member" "billing_detacher_run_invoker" {
  project = var.project_id
  role    = "roles/run.invoker"
  member  = "serviceAccount:${google_service_account.billing_detacher.email}"
}

# Deploy the Cloud Function v2
resource "google_cloudfunctions2_function" "billing_detacher" {
  name        = "billing-detacher"
  location    = var.region
  project     = var.project_id
  description = "Cloud Function to programmatically detach billing account when budget limit is breached"

  build_config {
    runtime     = "nodejs20"
    entry_point = "stopBilling"
    source {
      storage_source {
        bucket = google_storage_bucket.function_bucket.name
        object = google_storage_bucket_object.function_zip.name
      }
    }
  }

  service_config {
    max_instance_count = 1
    min_instance_count = 0
    available_memory   = "256Mi"
    timeout_seconds     = 60
    service_account_email = google_service_account.billing_detacher.email
    
    environment_variables = {
      GCP_PROJECT = var.project_id
    }
  }

  event_trigger {
    trigger_region        = var.region
    event_type            = "google.cloud.pubsub.topic.v1.messagePublished"
    pubsub_topic          = google_pubsub_topic.budget_notifications.id
    retry_policy          = "RETRY_POLICY_DO_NOT_RETRY"
    service_account_email = google_service_account.billing_detacher.email
  }

  depends_on = [
    google_project_service.enabled_apis
  ]
}

# ==============================================================================
# 3. IDENTITY & LEAST-PRIVILEGE IAM
# ==============================================================================

# Equivalent gcloud commands:
# gcloud iam service-accounts create counter-orchestrator --display-name="Counter Orchestrator Agent" --project=PROJECT_ID
# gcloud iam service-accounts create counter-catalog --display-name="Counter Catalog Agent" --project=PROJECT_ID
# gcloud iam service-accounts create counter-pricing --display-name="Counter Pricing Agent" --project=PROJECT_ID
# gcloud iam service-accounts create counter-buyer-test --display-name="Counter Buyer Test Agent" --project=PROJECT_ID

resource "google_service_account" "orchestrator" {
  account_id   = "counter-orchestrator"
  display_name = "Counter Orchestrator Agent"
  project      = var.project_id
}

resource "google_service_account" "catalog" {
  account_id   = "counter-catalog"
  display_name = "Counter Catalog Agent"
  project      = var.project_id
}

resource "google_service_account" "pricing" {
  account_id   = "counter-pricing"
  display_name = "Counter Pricing Agent"
  project      = var.project_id
}

resource "google_service_account" "buyer_test" {
  account_id   = "counter-buyer-test"
  display_name = "Counter Buyer Test Agent"
  project      = var.project_id
}

# --- Project-Level IAM Bindings (Least-Privilege) ---
# Equivalent gcloud commands:
# gcloud projects add-iam-policy-binding PROJECT_ID --member="serviceAccount:counter-orchestrator@PROJECT_ID.iam.gserviceaccount.com" --role="roles/aiplatform.user"
# gcloud projects add-iam-policy-binding PROJECT_ID --member="serviceAccount:counter-orchestrator@PROJECT_ID.iam.gserviceaccount.com" --role="roles/cloudtrace.agent"
# ... [and so on for trace, logs, and monitoring writer roles on each SA]

locals {
  # Map agents to project-level roles they need.
  # We strictly avoid roles/owner and roles/editor.
  agent_project_roles = [
    # Orchestrator
    { sa_id = "counter-orchestrator", role = "roles/aiplatform.user" },
    { sa_id = "counter-orchestrator", role = "roles/cloudtrace.agent" },
    { sa_id = "counter-orchestrator", role = "roles/logging.logWriter" },
    { sa_id = "counter-orchestrator", role = "roles/monitoring.metricWriter" },
    
    # Catalog Agent
    { sa_id = "counter-catalog", role = "roles/aiplatform.user" },
    { sa_id = "counter-catalog", role = "roles/cloudtrace.agent" },
    { sa_id = "counter-catalog", role = "roles/logging.logWriter" },
    { sa_id = "counter-catalog", role = "roles/monitoring.metricWriter" },
    
    # Pricing Agent
    { sa_id = "counter-pricing", role = "roles/cloudtrace.agent" },
    { sa_id = "counter-pricing", role = "roles/logging.logWriter" },
    { sa_id = "counter-pricing", role = "roles/monitoring.metricWriter" },
    
    # Buyer Test Agent
    { sa_id = "counter-buyer-test", role = "roles/cloudtrace.agent" },
    { sa_id = "counter-buyer-test", role = "roles/logging.logWriter" },
    { sa_id = "counter-buyer-test", role = "roles/monitoring.metricWriter" },
  ]
}

resource "google_project_iam_member" "agent_roles" {
  for_each = { for idx, val in local.agent_project_roles : "${val.sa_id}-${val.role}" => val }
  project  = var.project_id
  role     = each.value.role
  member   = "serviceAccount:${each.value.sa_id}@${var.project_id}.iam.gserviceaccount.com"
}

# --- Workload Identity Bindings for Kubernetes (GKE) ---
# Equivalent gcloud commands:
# gcloud iam service-accounts add-iam-policy-binding counter-orchestrator@PROJECT_ID.iam.gserviceaccount.com \
#   --role="roles/iam.workloadIdentityUser" \
#   --member="serviceAccount:PROJECT_ID.svc.id.goog[counter/orchestrator-ksa]" \
#   --project=PROJECT_ID

resource "google_service_account_iam_member" "orchestrator_gke_identity" {
  count              = var.enable_gke ? 1 : 0
  service_account_id = google_service_account.orchestrator.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[counter/orchestrator-ksa]"

  depends_on = [google_container_cluster.primary]
}

resource "google_service_account_iam_member" "catalog_gke_identity" {
  count              = var.enable_gke ? 1 : 0
  service_account_id = google_service_account.catalog.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[counter/catalog-ksa]"

  depends_on = [google_container_cluster.primary]
}

# ==============================================================================
# 4. SECRETS (SECRET MANAGER - EMPTY PLACEHOLDERS)
# ==============================================================================

# Equivalent gcloud commands:
# gcloud secrets create vector-db-api-key --project=PROJECT_ID
# gcloud secrets create a2a-signing-key --project=PROJECT_ID
# gcloud secrets create third-party-api-key --project=PROJECT_ID

resource "google_secret_manager_secret" "vector_db_api_key" {
  secret_id = "vector-db-api-key"
  project   = var.project_id
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret" "a2a_signing_key" {
  secret_id = "a2a-signing-key"
  project   = var.project_id
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret" "third_party_api_key" {
  secret_id = "third-party-api-key"
  project   = var.project_id
  replication {
    auto {}
  }
}

# --- Specific Secret Bindings (Strictly Bound Access) ---
# Equivalent gcloud commands:
# gcloud secrets add-iam-policy-binding vector-db-api-key --member="serviceAccount:counter-orchestrator@PROJECT_ID.iam.gserviceaccount.com" --role="roles/secretmanager.secretAccessor" --project=PROJECT_ID
# ... [and so on for each mapped accessor]

# vector-db-api-key accessor: Catalog Agent & Orchestrator Agent
resource "google_secret_manager_secret_iam_member" "vector_db_accessor_catalog" {
  secret_id = google_secret_manager_secret.vector_db_api_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.catalog.email}"
}

resource "google_secret_manager_secret_iam_member" "vector_db_accessor_orchestrator" {
  secret_id = google_secret_manager_secret.vector_db_api_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.orchestrator.email}"
}

# a2a-signing-key accessor: Orchestrator Agent only
resource "google_secret_manager_secret_iam_member" "a2a_signing_accessor_orchestrator" {
  secret_id = google_secret_manager_secret.a2a_signing_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.orchestrator.email}"
}

# third-party-api-key accessor: Orchestrator Agent & Buyer Test Agent
resource "google_secret_manager_secret_iam_member" "third_party_accessor_orchestrator" {
  secret_id = google_secret_manager_secret.third_party_api_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.orchestrator.email}"
}

resource "google_secret_manager_secret_iam_member" "third_party_accessor_buyer" {
  secret_id = google_secret_manager_secret.third_party_api_key.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.buyer_test.email}"
}

# ==============================================================================
# 5. DATA / RETRIEVAL
# ==============================================================================

# --- Cloud Storage Buckets ---
# Equivalent gcloud commands:
# gcloud storage buckets create gs://counter-documents-RANDOM_SUFFIX --location=us-central1 --project=PROJECT_ID
# gcloud storage buckets create gs://counter-agent-cards-RANDOM_SUFFIX --location=us-central1 --project=PROJECT_ID

resource "google_storage_bucket" "documents" {
  name                        = "counter-documents-${random_id.bucket_suffix.hex}"
  location                    = var.region
  project                     = var.project_id
  force_destroy               = true # Set to false for actual production to prevent accidental deletion
  uniform_bucket_level_access = true
}

resource "google_storage_bucket" "agent_cards" {
  name                        = "counter-agent-cards-${random_id.bucket_suffix.hex}"
  location                    = var.region
  project                     = var.project_id
  force_destroy               = true
  uniform_bucket_level_access = true
}

# --- Cloud Storage IAM Policies (Strictly Restricting GCS Access) ---
# Documents Bucket: Catalog (Read/Write), Orchestrator (Read Only)
# Agent Cards Bucket: Orchestrator (Read/Write)

resource "google_storage_bucket_iam_member" "docs_catalog" {
  bucket = google_storage_bucket.documents.name
  role   = "roles/storage.objectAdmin" # Read/Write
  member = "serviceAccount:${google_service_account.catalog.email}"
}

resource "google_storage_bucket_iam_member" "docs_orchestrator" {
  bucket = google_storage_bucket.documents.name
  role   = "roles/storage.objectViewer" # Read Only
  member = "serviceAccount:${google_service_account.orchestrator.email}"
}

resource "google_storage_bucket_iam_member" "cards_orchestrator" {
  bucket = google_storage_bucket.agent_cards.name
  role   = "roles/storage.objectAdmin" # Read/Write
  member = "serviceAccount:${google_service_account.orchestrator.email}"
}

# --- Vertex AI Vector Search (Index & Endpoint) ---
# Equivalent gcloud commands:
# gcloud ai indexes create --display-name="counter-vector-index" --dimensions=768 --distance-measure-type=COSINE --project=PROJECT_ID --region=us-central1
# gcloud ai index-endpoints create --display-name="counter-vector-endpoint" --public-endpoint-enabled --project=PROJECT_ID --region=us-central1

# Only provision Vertex AI Vector Search if use_pinecone is FALSE.
resource "google_vertex_ai_index" "vector_index" {
  count        = var.use_pinecone ? 0 : 1
  display_name = "counter-vector-index"
  region       = var.region
  project      = var.project_id
  description  = "Vertex AI Vector Search Index for Counter retrieval"

  # Standard configuration for Gemini text-embedding models (dimensions=768)
  metadata {
    contents_delta_uri = "gs://${google_storage_bucket.documents.name}/index-metadata"
    config {
      dimensions                  = 768
      approximate_neighbors_count = 150
      distance_measure_type       = "COSINE_DISTANCE"
      feature_norm_type           = "UNIT_L2_NORM"
      algorithm_config {
        brute_force_config {}
      }
    }
  }

  lifecycle {
    ignore_changes = [metadata[0].config[0].approximate_neighbors_count]
  }

  depends_on = [google_project_service.enabled_apis]
}

resource "google_vertex_ai_index_endpoint" "vector_endpoint" {
  count                   = var.use_pinecone ? 0 : 1
  display_name            = "counter-vector-endpoint"
  region                  = var.region
  project                 = var.project_id
  description             = "Endpoint hosting the Counter vector index"
  public_endpoint_enabled = true # Demo-grade public endpoint secured by GCP IAM auth

  depends_on = [google_project_service.enabled_apis]
}

# Note: In production, you would attach the Index to the Index Endpoint via:
# resource "google_vertex_ai_index_endpoint_deployed_index" "deployed_index" { ... }
# We omit actual deployment resource here because deploying indexes incurs substantial baseline 
# costs immediately (~$100+/mo). This endpoint is ready for deployment in outputs.

# ==============================================================================
# 6. DEPLOY TARGETS
# ==============================================================================

# --- Artifact Registry ---
# Equivalent gcloud command:
# gcloud artifacts repositories create counter-repo --repository-format=docker --location=us-central1 --description="Docker repository for Counter agents" --project=PROJECT_ID

resource "google_artifact_registry_repository" "repo" {
  location      = var.region
  repository_id = "counter-repo"
  project       = var.project_id
  description   = "Docker registry for Counter container images"
  format        = "DOCKER"

  depends_on = [google_project_service.enabled_apis]
}

# --- GKE Autopilot Cluster ---
# Equivalent gcloud command:
# gcloud container clusters create-auto counter-cluster --region=us-central1 --project=PROJECT_ID

resource "google_container_cluster" "primary" {
  count    = var.enable_gke ? 1 : 0
  name     = "counter-cluster"
  location = var.region
  project  = var.project_id

  enable_autopilot = true

  ip_allocation_policy {}

  release_channel {
    channel = "REGULAR"
  }

  depends_on = [google_project_service.enabled_apis]
}

# --- Cloud Run (Default Deploy Target Boilerplate) ---
# Equivalent gcloud command:
# gcloud run deploy counter-orchestrator-gateway --image=us-central1-docker.pkg.dev/PROJECT_ID/counter-repo/orchestrator:latest \
#   --service-account=counter-orchestrator@PROJECT_ID.iam.gserviceaccount.com --region=us-central1 --allow-unauthenticated --project=PROJECT_ID

# Deploying a boilerplate hello-world image to establish the target.
# Users will replace this image with their built agent.
resource "google_cloud_run_v2_service" "orchestrator_gateway" {
  name     = "counter-orchestrator-gateway"
  location = var.region
  project  = var.project_id

  template {
    service_account = google_service_account.orchestrator.email
    containers {
      image = "us-docker.pkg.dev/cloudrun/container/hello:latest"
      
      env {
        name  = "PROJECT_ID"
        value = var.project_id
      }
      env {
        name  = "GCP_REGION"
        value = var.region
      }
      env {
        name  = "A2A_SIGNING_KEY_SECRET_ID"
        value = google_secret_manager_secret.a2a_signing_key.secret_id
      }
      env {
        name  = "VECTOR_DB_SECRET_ID"
        value = google_secret_manager_secret.vector_db_api_key.secret_id
      }
    }
  }

  traffic {
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
    percent = 100
  }

  depends_on = [google_project_service.enabled_apis]
}

# Make Cloud Run Orchestrator Endpoint Publicly Accessible (Demo Mode Gateway)
# Equivalent gcloud command:
# gcloud run services add-iam-policy-binding counter-orchestrator-gateway --member="allUsers" --role="roles/run.invoker" --region=us-central1 --project=PROJECT_ID
resource "google_cloud_run_v2_service_iam_member" "gateway_public" {
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.orchestrator_gateway.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# ==============================================================================
# 7. APIGEE PROVISIONING (IF ENABLED)
# ==============================================================================

# Equivalent gcloud commands (if enabled):
# gcloud apigee organizations create --project=PROJECT_ID --analytics-region=us-central1
# gcloud apigee environments create --org=PROJECT_ID --name=dev

resource "google_apigee_organization" "apigee" {
  count            = var.enable_apigee ? 1 : 0
  analytics_region = var.region
  project_id       = var.project_id
  billing_type     = "EVALUATION" # Best for demos and dev-grade instances

  depends_on = [google_project_service.apigee_apis]
}

resource "google_apigee_environment" "apigee_env" {
  count           = var.enable_apigee ? 1 : 0
  org_id          = google_apigee_organization.apigee[0].id
  name            = "dev"
  description     = "Dev environment for Counter Gateway routing/policies"
  deployment_type = "PROXY"
}
