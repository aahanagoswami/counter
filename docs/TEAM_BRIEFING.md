# Counter — Team Briefing & Discussion Guide

## What is Counter?

Counter is an **agentic commerce gateway** — a system where AI agents negotiate, buy, and sell on behalf of humans. A buyer agent says "I want product X under $50 by Friday" and a merchant agent figures out if it can fulfill that, checks inventory, pricing, and settles the deal. All agent-to-agent, with human oversight.

**One-sentence pitch:** "Make merchants agent-readable, agent-payable, and agent-trustworthy — without building anything themselves."

---

## The Stack

| Layer | Technology | Why this one |
|-------|-----------|-------------|
| Agent framework | **ADK 2.x** (Google) | Native Gemini integration, built-in MCP/A2A support, eval framework |
| LLM | **Gemini 2.5 Flash** (demo) / Pro (enterprise) | Cost-effective, fast, strong tool-use. Flash is 10x cheaper than Pro |
| Agent-to-Agent | **A2A protocol** (Linux Foundation) | Open standard for cross-boundary agent communication with signed identity |
| Tool protocol | **MCP** (Model Context Protocol) | Standard way for agents to discover and use tools |
| Payment rail | **AP2** (Google Agentic Commerce) | Verifiable payment mandates as W3C credentials |
| Backend | **FastAPI** + SSE streaming | Async Python, simple to deploy, Cloud Run compatible |
| Vector search | **Pinecone** (demo) / Vertex AI Vector Search (enterprise) | Pinecone free tier = $0. Vertex = managed GCP-native |
| Deploy | **Cloud Run** (demo) / GKE Autopilot (enterprise) | Cloud Run scales to zero ($0 idle). GKE for persistent multi-agent mesh |
| Infra-as-code | **Terraform** | Reproducible, auditable, toggle-based demo/enterprise switch |

---

## Architecture (Week 1 — Walking Skeleton)

```
┌─────────────────────────────────────────────────────────┐
│  Browser (vanilla HTML/JS chat UI)                      │
│  └─ POST /chat {message, session_id}                    │
└────────────────────┬────────────────────────────────────┘
                     │ SSE stream
┌────────────────────▼────────────────────────────────────┐
│  FastAPI Gateway (Cloud Run)                            │
│  ├─ /health — readiness probe                           │
│  └─ /chat — orchestrates agent + streams response       │
└────────────────────┬────────────────────────────────────┘
                     │
┌────────────────────▼────────────────────────────────────┐
│  ADK Merchant Agent (Gemini Flash)                      │
│  ├─ System prompt: commerce persona                     │
│  ├─ before_model_callback: RAG grounding injection      │
│  └─ Tools:                                              │
│     ├─ search_products(query, category)                 │
│     ├─ get_product_details(product_id)                  │
│     └─ check_inventory(product_id)                      │
└──────┬──────────────────────────────┬───────────────────┘
       │                              │
┌──────▼──────────┐    ┌──────────────▼──────────────────┐
│  JSON Catalog   │    │  RAG Pipeline                   │
│  (20 products)  │    │  ├─ Embed query (text-embed-005)│
│                 │    │  ├─ Pinecone vector search      │
│                 │    │  └─ Inject policy context        │
└─────────────────┘    └─────────────────────────────────┘
```

---

## Demo vs Enterprise — The Toggle

Everything is built behind interfaces. Switching from demo to enterprise is a config change, not a rewrite.

```
terraform.tfvars:
  use_pinecone = true   →  false  (Vertex AI Vector Search)
  enable_gke   = false  →  true   (GKE Autopilot)
  enable_apigee = false →  true   (Apigee API Gateway)

.env:
  MODEL_NAME = gemini-2.5-flash  →  gemini-2.5-pro
```

**Code architecture that enables this:**
- `VectorStore` abstract base class → `PineconeVectorStore` (now) / `VertexVectorStore` (later)
- Model name parameterized via config, never hardcoded
- Agents are stateless containers — same Docker image runs on Cloud Run or GKE
- Apigee is an optional layer in front, agents work without it

**Demo cost: ~$1-4/month.** Enterprise: ~$200+/month.

---

## 3-Week Roadmap Summary

| Week | Theme | End State |
|------|-------|-----------|
| **1** | Spine + Retrieval | Question → agent → catalog tool → grounded response on Cloud Run |
| **2** | Multi-agent + Commerce | Buyer agent → A2A → merchant mesh → AP2 mandate → settled cart |
| **3** | Trust + Governance | OTel traces, audit log, guardrails, live demo, marketplace listing |

**The arc:** Week 1 = merchant becomes agent-readable. Week 2 = buyer can transact safely. Week 3 = with trust, audit, and a story you can sell.

---

## Who Buys This?

**Phase 1 (land):** One payment platform or PSP (Stripe/Adyen/Square type) as a design partner. They want to offer agentic commerce to their merchants without building it. Revenue: annual license or rev-share on agent-driven GMV.

**Phase 2 (expand):** Merchants directly via Shopify/Adobe app stores. Revenue: metered per agent-transaction or tiered SaaS.

**Moat:** Trust. The governance dashboard (signed mandates, audit trail, guardrails) is both the differentiator and the procurement gate.

---

## Key Discussion Points for Tomorrow

### 1. Architecture Decisions (ADRs needed)

- **Vector store choice:** We went Pinecone (free tier) for demo. Is this the right default? Should we evaluate ChromaDB (in-process, zero cost) as an even simpler alternative?
- **RAG strategy:** We're using `before_model_callback` to always inject grounding context. Alternative: make RAG a tool the LLM decides when to call. Tradeoff: reliability vs flexibility. Current choice prioritizes reliability.
- **Session management:** Using `InMemorySessionService` (sessions lost on restart). When do we need persistent sessions? Firestore? Redis?

### 2. Week 1 Priorities

- **What's the minimum demo that's impressive?** A chat where you ask about products and policies and get grounded, cited answers — is that enough for Week 1, or do we need cart functionality?
- **MCP tools scope:** We have search/details/inventory. Do we need `add_to_cart` in Week 1 or is that Week 2?
- **Eval harness:** The plan calls for retrieval eval before optimizing. What metrics? Recall@K? Answer faithfulness? How much do we invest here in Week 1?

### 3. Technical Risks

- **ADK 2.x maturity:** ADK 2.3.0 is relatively new. We're using `before_model_callback`, `Runner`, and `InMemorySessionService`. Any experience with these APIs? Known gotchas?
- **Pinecone free tier limits:** 1 index, 100K vectors, limited QPS. Sufficient for demo but what about load testing?
- **Cloud Run cold starts:** Scale-to-zero saves money but first request takes 5-10s. Acceptable for demo? Warm before presenting?

### 4. GTM & Product

- **Who's the first design partner?** Do we have a PSP or platform contact to approach after Week 2?
- **Open-source strategy:** Repo is now public. What's the open-core boundary? What's free vs paid?
- **Agent Card as marketplace listing:** The A2A Agent Card we build in Week 2 IS the Cloud Marketplace artifact. Is the team aligned on this dual-use?

### 5. Cross-Functional Needs

- **Security review:** Per-agent service accounts with least-privilege IAM are set up. Signed Agent Cards in Week 2. Any additional security concerns?
- **Data:** Synthetic data is ready (20 products, 5 policies, 3 buyer profiles). Do we need more variety? Different product categories?
- **Observability:** OTel is in the dependency list but not wired yet (Week 3). Should we start tracing earlier?

---

## What's Built So Far

### Infrastructure (complete)
- GCP project `counter-06292026` with $20 budget + auto-billing-detach
- Cloud Run gateway, 4 service accounts, 3 secrets, 2 storage buckets
- Artifact Registry for Docker images
- All APIs enabled (Vertex AI, Cloud Run, IAM, Secret Manager, etc.)
- Demo/enterprise toggles in Terraform

### Application (in progress — Week 1)
- Project scaffolding: `pyproject.toml`, dependencies installed, config system
- Synthetic data: 20 products, 5 policy docs, 3 buyer profiles
- Directory structure ready for agent, tools, RAG, API code
- Next: catalog tools → vector store → agent → backend → UI → deploy

---

## How to Run Locally (once Week 1 build is complete)

```bash
git clone <repo-url>
cd Counter
pip install -e ".[dev]"
cp .env.example .env
# Edit .env with Pinecone API key
python scripts/seed_vectors.py
uvicorn counter.main:app --reload
# Open http://localhost:8000
```

---

## Quick Reference

| Resource | Location |
|----------|----------|
| 3-Week Plan | `Counter_3Week_Plan.md` |
| Daily Plan | `Counter_Daily_Plan.md` |
| Infra (Terraform) | `counter-infra/` |
| App Code | `src/counter/` |
| Synthetic Data | `data/` |
| GCP Console | `console.cloud.google.com/home?project=counter-06292026` |
