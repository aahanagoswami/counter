# Counter — Agentic Commerce Gateway

AI agents that negotiate, buy, and sell on behalf of humans.

**Stack:** ADK 2.x · MCP · A2A · AP2 · Gemini Flash · FastAPI · Pinecone · Cloud Run

## Architecture

```
Browser (chat UI)
  → POST /chat
    → FastAPI gateway
      → ADK Merchant Agent (Gemini Flash)
        → MCP Tools: search_products, get_product_details, check_inventory
        → RAG Grounding: policy docs via Pinecone vector search
      → SSE stream response
    → User sees grounded answer with source citations
```

## Quick Start

```bash
# 1. Install dependencies
pip install -e ".[dev]"

# 2. Set up environment
cp .env.example .env
# Edit .env with your Pinecone API key and GCP project

# 3. Seed policy docs into Pinecone
python scripts/seed_vectors.py

# 4. Run locally
uvicorn counter.main:app --reload

# 5. Open browser
open http://localhost:8000
```

## Deploy to Cloud Run

```bash
bash scripts/deploy.sh
```

## Demo vs Enterprise

Three flags in `counter-infra/terraform.tfvars` switch to enterprise grade:

| Flag | Demo (current) | Enterprise |
|------|---------------|------------|
| `use_pinecone` | `true` (free tier) | `false` → Vertex AI Vector Search |
| `enable_gke` | `false` (Cloud Run) | `true` → GKE Autopilot |
| `enable_apigee` | `false` (direct) | `true` → Apigee API gateway |

All vendor-dependent code is behind interfaces (`VectorStore`, parameterized model names). Switching is a config change, not a rewrite.

## Project Structure

```
src/counter/
├── config.py          # pydantic-settings, demo/enterprise toggle
├── main.py            # FastAPI app
├── api/               # HTTP endpoints (/chat, /health)
├── agent/             # ADK merchant agent + system prompts
├── tools/             # MCP catalog tools (search, details, inventory)
├── rag/               # RAG grounding pipeline
│   └── vectorstore/   # VectorStore ABC + Pinecone implementation
└── static/            # Chat UI (vanilla HTML/JS)
```

## Cost

Demo mode runs under **$5/month** on GCP. See `counter-infra/terraform.tfvars` for budget controls.
