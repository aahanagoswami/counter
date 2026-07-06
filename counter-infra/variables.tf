variable "project_id" {
  description = "The GCP Project ID where resources will be provisioned."
  type        = string
}

variable "region" {
  description = "The primary GCP region for resource deployment."
  type        = string
  default     = "us-central1"
}

variable "billing_account" {
  description = "The Billing Account ID to link to the budget."
  type        = string
}

variable "monthly_budget" {
  description = "The monthly budget limit in USD."
  type        = number
  default     = 20
}

variable "enable_apigee" {
  description = "Toggle to enable or disable Apigee resources (heavy resource)."
  type        = bool
  default     = true
}

variable "use_pinecone" {
  description = "Toggle to use external Pinecone instead of Vertex AI Vector Search."
  type        = bool
  default     = false
}

variable "enable_gke" {
  description = "Toggle GKE cluster on/off. Off saves ~$72/month. Turn on when ready to deploy agents to K8s."
  type        = bool
  default     = false
}
