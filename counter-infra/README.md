# Counter Gateway: GCP Infrastructure

This directory contains the Terraform configuration to provision a production-shaped, demo-grade Google Cloud Platform (GCP) infrastructure for **Counter** — an agentic commerce gateway built on Google's Agent Development Kit (ADK 2.x), MCP, A2A, AP2, and Vertex AI.

---

## 📂 Directory Layout

*   [main.tf](file:///Users/ritupersonal/.gemini/antigravity/scratch/counter-infra/main.tf) - Provisions APIs, billing budgets, service accounts, IAM, secrets, storage, Vector Search, Artifact Registry, Cloud Run, and optional Apigee resources.
*   [variables.tf](file:///Users/ritupersonal/.gemini/antigravity/scratch/counter-infra/variables.tf) - Input variables, defaults, and toggles (Apigee, Pinecone).
*   [outputs.tf](file:///Users/ritupersonal/.gemini/antigravity/scratch/counter-infra/outputs.tf) - Outputs resource names, endpoints, and credentials paths.
*   [terraform.tfvars.example](file:///Users/ritupersonal/.gemini/antigravity/scratch/counter-infra/terraform.tfvars.example) - Template for local configurations.

---

## 🛠️ Step-by-Step Run Order & Prerequisites

### 1. One-Time Manual Prerequisites
These steps must be performed manually in the [GCP Console](https://console.cloud.google.com) before applying Terraform:

1.  **Billing Link**: Ensure your GCP project is linked to an active Billing Account. Verify this under *Billing > Account Management* in the GCP console.
2.  **Billing Permissions for Terraform**: The identity running Terraform must have the `Billing Account Administrator` or `Billing Account Costs Manager` role on the billing account to create the budget alerts resource.
3.  **Organization Policies**: If your organization enforces strict policies, you may need to request exemptions for:
    *   `iam.disableServiceAccountKeyCreation` (we enforce Keyless Workload Identity/OIDC, but if you require keys locally for testing, this policy might block you).
    *   `iam.allowedPolicyMemberDomains` (if domain-restricted sharing is active, allowing `allUsers` invoker binding on the Cloud Run gateway might fail).
4.  **Vertex AI Model Garden (Claude Access)**:
    *   Navigate to *Vertex AI > Model Garden* in the GCP Console.
    *   Search for **Claude** (e.g., Claude 3.5 Sonnet / Claude 3 Opus).
    *   Click **Enable** and accept Anthropic's Terms of Service.

### 2. Configure Variables
Copy the template variable file and fill in your project credentials:
```bash
cp terraform.tfvars.example terraform.tfvars
```
Edit `terraform.tfvars` with your `project_id` and `billing_account`.

### 3. Initialize & Deploy Infrastructure
Run the following commands from this directory:

```bash
# Initialize Terraform and download providers
terraform init

# Perform a dry-run validation of the resources to be created
terraform plan

# Apply the configuration to deploy the infrastructure
terraform apply
```

---

## 🔒 Security, IAM & Identity Architectures

### 1. Keyless Workload Identity (GSA to KSA Mapping)
No long-lived JSON service account keys are created in this setup. Instead:
*   **On Cloud Run**: The service runs directly associated with its designated Google Service Account (GSA). GCP injects credentials automatically.
*   **On GKE**: GKE Workload Identity maps the Kubernetes Service Account (KSA) in the `counter` namespace directly to the GSA. The IAM mapping for this is provisioned in `main.tf` via the `google_service_account_iam_member` resource.

### 2. Recommended A2A OAuth 2.0 Machine-to-Machine (M2M) Token Pattern
For secure Agent-to-Agent (A2A) interactions, agents should utilize Google OIDC identity tokens:
1.  **Token Generation (Caller)**: The calling agent (e.g., `counter-orchestrator`) queries the GCP metadata server to obtain an ID token targeting the audience of the receiving agent (e.g., the URL of `counter-catalog` on Cloud Run):
    ```bash
    curl -H "Metadata-Flavor: Google" \
      "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/identity?audience=RECEIVER_AUDIENCE_URL"
    ```
2.  **Header Propagation**: The caller attaches this token to the `Authorization` header:
    ```http
    Authorization: Bearer <OIDC_ID_TOKEN>
    ```
3.  **Verification (Receiver)**: The receiving agent (or Google Cloud Run's IAM layer) validates the token against Google's public certificates. This guarantees authentic, tamper-proof, service-to-service validation.

### 3. Agent Cards Signing
For A2A card exchange (containing capabilities and signature), the orchestrator retrieves the signing private key from Secret Manager (`a2a-signing-key`), signs the card JWT, and writes the public metadata card to the designated GCS bucket (`counter-agent-cards-<suffix>`).

---

## 📈 Observability & Trace Propagation
All service accounts are granted the `roles/cloudtrace.agent` role to write traces directly to Cloud Trace.

### Exporting OpenTelemetry Traces
To propagate distributed tracing context across agents (Orchestrator ➔ Catalog ➔ Pricing) using OpenTelemetry:
1.  **Configure Exporter**: Initialize the OpenTelemetry Node/Python SDK in your agent code with the **Google Cloud Trace Exporter**:
    ```python
    from opentelemetry import trace
    from opentelemetry.sdk.trace import TracerProvider
    from opentelemetry.exporter.gcp.trace import CloudTraceSpanExporter

    trace.set_tracer_provider(TracerProvider())
    trace.get_tracer_provider().add_span_processor(
        SimpleSpanProcessor(CloudTraceSpanExporter())
    )
    ```
2.  **Context Propagation (W3C standard)**: When making downstream HTTP requests, the calling agent injects the `traceparent` header containing the trace ID, span ID, and flags.
3.  **Context Extraction**: The downstream agent extracts `traceparent` from the request headers to child-span its work under the same parent context. This ensures a unified span journey is visualizable inside Google Cloud Trace.

---

## 🤖 Model Routing

*   **Gemini 2.5 Flash / Pro**: Accessible out-of-the-box once the `aiplatform` API is enabled. Agents simply make Vertex AI SDK calls with the target model string (e.g., `gemini-2.5-flash` or `gemini-2.5-pro`).
*   **Claude 3/3.5 (via Model Garden)**: Once enabled manually in the console (see Prerequisites), invoke it directly using the standard Vertex AI SDK pointing to the model path:
    ```python
    # Example using Python Vertex AI SDK
    model = GenerativeModel("projects/PROJECT_ID/locations/us-central1/publishers/anthropic/models/claude-3-5-sonnet@latest")
    ```

---

## 💸 Ongoing Cost Assessment & Surprises
To keep your billing low (under the free tier / budget of $20/month), pay attention to the following:

| Resource | Cost Type | Details | Mitigation |
| :--- | :--- | :--- | :--- |
| **Vertex AI Vector Search** | Hourly Base Cost | Index endpoints deployed to public/private networks incur ongoing hourly baseline infrastructure costs (~$100+/mo). | In this code, the Vector Search Index & Endpoint are created but **no index is deployed**. This is cost-free until you deploy. Set `use_pinecone = true` to skip entirely. |
| **Apigee (Evaluation)** | Fixed Lifespan | The Apigee Evaluation organization is cost-free but is restricted to a **60-day lifespan**, after which it is automatically deleted. | Toggle `enable_apigee = false` in `terraform.tfvars` if Apigee is not needed for your immediate demo. |
| **Cloud Run** | Pay-as-you-go | Charged per millisecond of execution. Generous free tier. | Scale to 0 instances (default behavior) when there is no traffic. |
| **Cloud Storage** | Storage-based | Negligible cost for small demo files (< $0.02 / GB). | Empty GCS buckets when destroying. |

---

## 🗑️ Teardown & Clean Up
To remove all provisioned infrastructure and halt all ongoing charges, execute:

```bash
terraform destroy
```

> [!CAUTION]
> Destroying the environment will delete the Artifact Registry docker images, Secret Manager metadata placeholders, and Cloud Storage buckets containing documents and agent cards. Ensure you back up any critical files before running the command.
