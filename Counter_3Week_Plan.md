# Counter — Agentic Commerce Gateway
### 3-Week Build + Learn + Articulate Plan

**Stack (latest, locked):** ADK 2.x · MCP · A2A v1.x · AP2 · Vertex / Gemini Enterprise Agent Platform (Agent Engine)
**Flow:** UI → Backend → Agent → Infra → Monitoring/Governance
**Cadence:** 3 discussions/week + self-days for build, learning, and articulation
**End state:** a 10-min live demo + a thin, sellable product slice

**Daily loop (architect edition):** Learn/build → write an ADR (decision + rejected alternative) → diagram the layer → articulate in two registers (60-sec exec value/risk + 5-min eng depth/failure modes) → note where you stumbled → that's tomorrow's gap.

---

## WEEK 0 — Setup: Infra / License / Data
*Do this before Week 1. Goal: every account live, repo scaffolded, "hello agent" running. The big message: an MVP needs almost no paid licenses — mostly free tiers + GCP consumption.*

### Infra & accounts (GCP-primary)
- [ ] Create a Google Cloud project with **billing enabled**; set a **budget alert** (FinOps habit from day 1).
- [ ] Enable APIs: **Vertex AI / Gemini Enterprise Agent Platform**, **Agent Engine**, **Cloud Run** + **GKE** (deploy targets), **Cloud Trace / Logging / Monitoring** (OTel), **Secret Manager**, **IAM**, **Apigee** (API→MCP bridge — can defer to Week 1).
- [ ] Confirm model access in **Model Garden**: Gemini 2.5 Flash/Pro (primary), and optionally **Claude via Vertex** for multi-model routing.

### Frameworks / SDKs / protocols (all free / open-source)
- [ ] **ADK 2.x** — `pip install "google-adk[gcp,mcp,a2a,eval]"` (Python 3.10+). Verify `adk web` and `adk run` locally.
- [ ] **MCP** — use Google's managed MCP servers where they fit; add an MCP server SDK for custom tools (catalog, inventory, returns).
- [ ] **A2A** — A2A SDK (Linux Foundation `a2aproject`); plan for **signed Agent Cards** (generate signing keys).
- [ ] **AP2** — clone `google-agentic-commerce/AP2` for mandate schemas + reference flow. **Mock the payment network** for the demo (no real network needed).

### Data / stores
- [ ] **Vector store:** Pinecone (free starter tier) *or* Vertex AI Vector Search — pick one (ADR).
- [ ] **Enterprise search:** Elastic (Cloud trial or local OSS) for grounding/RAG over policy/returns docs.
- [ ] **Graph DB (optional):** Neo4j Aura free tier — only if you want a catalog/relationship graph; not required for MVP.
- [ ] **Synthetic data (no PII):** mock product catalog (JSON/CSV), inventory, returns/policy docs, buyer profiles. For the credit branch: synthetic applicant/credit data.

### Identity / security (set up early — pays off in Week 3)
- [ ] Per-agent identity via **OAuth 2.0 M2M / service accounts**, short-lived scoped tokens.
- [ ] **Secret Manager** for keys; signing keys for Agent Cards.

### Engineering hygiene
- [ ] Git repo + CI (GitHub Actions); Python env (`uv` or venv).
- [ ] **OpenTelemetry** instrumentation → Cloud Trace; plan **W3C traceparent** propagation across A2A hops.
- [ ] ADK **eval** scaffolding.

### Day-0 decisions (write as ADRs)
- [ ] Vector store: Pinecone vs Vertex Vector Search
- [ ] Deploy target: Cloud Run (simple) vs Agent Engine (managed) vs GKE
- [ ] Language: Python (single) for ADK
- [ ] Mandate handling: mock AP2 settlement for demo

**Week 0 Definition of Done:** a single ADK agent runs locally, answers one grounded question from the mock catalog, and the repo + CI + tracing skeleton exist.

---

## WEEK 1 — UI → Backend → First Agent (the spine + retrieval)
*Theme: get a thin vertical slice working end-to-end, then deepen the UI/backend contract, the first ADK agent, an MCP catalog tool, and RAG grounding.*

**Discussion 1 — Foundation & framework architecture.** ADK 2.x graph Workflow Runtime vs LLM routing; deploy-target decision; walking-skeleton design; build-vs-buy-vs-standard.
**Discussion 2 — UI → Backend contract.** Merchant console + gateway API; session/state; the agent-facing API surface; streaming responses; where auth sits.
**Discussion 3 — First agent + MCP + RAG.** ADK merchant agent; MCP catalog/inventory tool; RAG grounding over returns/policy docs (Elastic hybrid + Pinecone); a retrieval-quality eval harness *before* optimizing.

**Self-day build tasks**
- [ ] Walking skeleton: UI → backend → 1 ADK agent → grounded "here's your cart" response
- [ ] Wire 1 MCP catalog tool
- [ ] RAG path grounded on returns/policy docs + retrieval eval
- [ ] ADRs: vector store, deploy target
- [ ] Articulate the architecture in both registers

**Cross-functional touchpoints:** Platform/SRE (deploy), Data Eng (catalog + retrieval).
**Week 1 DoD:** typed question → backend → ADK agent → MCP catalog tool → grounded response, deployed to a runnable target.

---

## WEEK 2 — Agent Layer Depth (multi-agent + A2A + AP2)
*Theme: the real agentic-commerce loop — composing agents, the cross-boundary handshake, and the payment rail.*

**Discussion 1 — Multi-agent orchestration.** Task decomposition; ADK graph Workflow Runtime; merchant specialists (catalog, pricing/eligibility, fulfillment, returns); Task API + human-in-the-loop; *when NOT to go multi-agent*.
**Discussion 2 — A2A boundary.** Buyer↔merchant handshake; signed Agent Cards + discovery; failure/timeout/retry across hops; trace propagation; the Agent-Card prompt-injection threat and how to defend (verify signatures, allowlist identities).
**Discussion 3 — AP2 + commerce.** AP2 Intent / Cart / Payment **Mandates** as W3C Verifiable Credentials; mandate verification + scope enforcement; mock settlement. *(Conceptual only: sketch the credit-decisioning A2A branch — a BNPL-style financing agent — as an architecture diagram + a stubbed A2A interface you narrate. Do not build it.)*

**Self-day build tasks**
- [ ] 3-agent merchant mesh (orchestrator + 2 specialists)
- [ ] Thin buyer agent (demo driver)
- [ ] One full A2A round trip, signed Agent Cards
- [ ] AP2 mandate creation + verification + scope check
- [ ] (Conceptual) credit-decisioning A2A interface: stub + diagram only — narrate, don't build
- [ ] ADRs: coordination pattern, A2A vs in-process
- [ ] Articulate the commerce loop end-to-end

**Cross-functional touchpoints:** Security/IAM (agent identity, signed cards), Payments/Risk (AP2 mandates).
**Week 2 DoD:** buyer agent → A2A → merchant mesh → AP2 mandate → settled cart, with a single trace spanning all hops.

---

## WEEK 3 — Infra → Monitoring → Governance + Show-and-Tell
*Theme: make it production-shaped, observable, and governable — then defend it. Trust is the product.*

**Discussion 1 — Infra hardening & lifecycle.** Agent Engine deployment; scaling; prompt/version registry; eval suite (trajectory + **mandate-scope adherence**); regression gates in CI.
**Discussion 2 — Monitoring + Responsible AI / MRM.** OTel end-to-end; **"Know Your Agent"** identity/fraud signals; guardrails; non-repudiable **audit log built from signed mandates**. *(Credit angle — conceptual: walk SR 11-7 model risk management, explainability, and fairness/bias as a talking exercise over the stubbed financing agent, not a live model.)* — the cross-functional-heavy week.
**Discussion 3 — Capstone review + articulation.** Full demo dry-run; hostile "review-board" Q&A; clean switching between exec value and eng depth; the **product/GTM framing** — who buys Counter, the wedge, pricing.

**Self-day build tasks**
- [ ] Deploy to Agent Engine; scaling sanity check
- [ ] OTel traces wired end-to-end + audit log
- [ ] Eval suite (trajectory + mandate-scope)
- [ ] One live guardrail (blocks an out-of-scope purchase)
- [ ] Governance / Responsible-AI scorecard
- [ ] Rehearse the demo twice, timed

**Cross-functional touchpoints:** Risk/MRM, Security, Compliance/Legal, FinOps.
**Week 3 DoD (the show-and-tell):** a buyer agent says *"order X under $Y arriving Friday,"* Counter negotiates over A2A, settles via an AP2 mandate, the console shows the signed Intent→Cart→Payment trace + audit log, and a guardrail blocks an out-of-scope purchase live.

---

## COMMERCIALIZATION TRACK (parallel, all 3 weeks)
*The goal is a sellable asset, so the build doubles as distribution collateral. Key synergy: the A2A Agent Card you build in Week 2 IS your Google Cloud Marketplace listing artifact.*

**Decide the sellable unit (can be layered):** A2A agent on a marketplace · standalone MCP connectors in MCP hubs · reference architecture as an accelerator/IP or Professional Services · open-core (free core, paid governance/audit/SLA).

**Channel strategy — ride procurement plumbing:**
- **Primary:** Google Cloud Marketplace, product type **"AI Agents as a Service (A2A)"** — co-sell, consolidated billing, validated-for-Gemini-Enterprise. Matches the GCP stack; needs an Agent Card you already have.
- **Fan-out (sequenced):** Microsoft Marketplace (MACC committed-spend drawdown = zero net-new procurement), Salesforce AgentExchange, and — if the ICP is merchants — the **Shopify / Adobe app stores** where merchants actually live.
- **Rule:** pick the ICP first; the channel follows the buyer's existing billing relationship. Multi-channel wins, but discovery (not shipping) is the bottleneck — treat each listing as a first-class product surface.

**Monetization options:** metered per agent-transaction / per mandate verified · tiered SaaS by volume · rev-share on agent-driven GMV · accelerator + support (fast cash).

**Moat = trust.** Enterprises only buy agentic SaaS with SSO, audit, and compliance controls — your Week 3 governance/audit dashboard is both the differentiator and the procurement gate.

**GTM sequence (chosen): land platform/PSP → expand to merchants.**
- *Phase 1 (Land):* one platform/PSP **design partner**, not a built self-serve product. Motion: direct BD + co-sell. Channel: Google Cloud Marketplace ("AI Agent as a Service, A2A"). Pricing: annual license or rev-share on agent-driven GMV. Proof needed: reference deployment + governance dashboard + signed-mandate audit trail (all produced by the build).
- *Phase 2 (Expand):* merchants, triggered by one live reference + a case study. Motion: self-serve through the platform's channel or a Shopify/Adobe app-store listing. Pricing: metered per agent-transaction or tiered SaaS.
- *Flip condition:* if easy access to a few lighthouse merchants exists, land those first for testimonials, then walk the logos into the platform deal.
- *Risk:* platform cycles are long — never let BD block the build; the demo + listing artifacts stand alone.

**IP/legal:** ADK, A2A, AP2, MCP are Apache-2.0 (commercial-friendly); use synthetic data; trademark the name; decide the open-core boundary.

**Per-week sales artifacts (build them as you go):**
- [ ] **Week 1:** ICP + one-page positioning ("become agent-readable, payable, trustworthy"); pick the primary channel
- [ ] **Week 2:** the signed **Agent Card** (= the Marketplace listing); packaging decision (A2A-as-a-Service vs SaaS vs open-core); pricing hypothesis
- [ ] **Week 3:** Marketplace listing draft + recorded demo video; the GTM/pitch (buyer, wedge, pricing, moat); the distribution fan-out sequence

---

## Cross-cutting (all 3 weeks)
- [ ] Maintain an **ADR log** and a **tradeoff journal**
- [ ] Practice articulation in **two registers** every build day
- [ ] Keep the **cross-functional owner map** current: Platform/SRE · Security/IAM · Risk/MRM · Data Eng · FinOps · Legal/Compliance
- [ ] Track the **product story** alongside the build: problem, buyer, wedge, pricing, moat

## Sellable-product checkpoints
- End of Week 1: "a merchant becomes agent-readable" — the value prop is demonstrable
- End of Week 2: "a buyer agent can transact safely" — the core loop works
- End of Week 3: "with trust, audit, and governance" — the thing a merchant would actually pay for
