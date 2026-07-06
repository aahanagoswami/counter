# Counter — 3-Week Daily Plan
### High-level daily activities, each with a goal and an outcome

**Rhythm per week:** Discussion (days 1/3/5) → Build (days 2/4/6) → Integrate + Articulate (day 7).
**Before Day 1:** Week 0 setup complete — GCP + ADK 2.x installed, repo + tracing skeleton, a "hello agent" runs locally.

---

## Week 1 — UI → Backend → First Agent (the spine + grounding)

**Day 1 — Discussion: Foundation & framework**
- [ ] Goal: Decide architecture + deploy target; design the walking skeleton.
- [ ] Outcome: An ADR + a one-page architecture sketch.

**Day 2 — Build: Walking skeleton**
- [ ] Goal: Get a thin slice running — UI → backend → one agent → a response.
- [ ] Outcome: A running skeleton that answers a typed question.

**Day 3 — Discussion: UI → Backend contract**
- [ ] Goal: Define the merchant console, gateway API, session/state, streaming.
- [ ] Outcome: API contract + a console wireframe.

**Day 4 — Build: Backend + UI**
- [ ] Goal: Implement the gateway API and a console that streams the reply.
- [ ] Outcome: Working UI that sends a question and shows a streamed answer.

**Day 5 — Discussion: First agent + MCP + grounding**
- [ ] Goal: Design the catalog tool and the retrieval/grounding path.
- [ ] Outcome: Tool contract + retrieval design + a retrieval-quality eval plan.

**Day 6 — Build: MCP tool + RAG**
- [ ] Goal: Wire one catalog/inventory tool and a grounded answer over policy/returns docs.
- [ ] Outcome: Agent answers a catalog question grounded in real data + a baseline eval score.

**Day 7 — Integrate + Articulate**
- [ ] Goal: Stitch the slice end-to-end; write ADRs; record a 5-min walkthrough; draft positioning.
- [ ] Outcome: Week-1 DoD met (question → agent → tool → grounded response) + ICP/positioning one-pager v1.

---

## Week 2 — Agent Layer Depth (multi-agent + A2A + AP2)

**Day 8 — Discussion: Multi-agent orchestration**
- [ ] Goal: Design task decomposition + the merchant mesh; decide when *not* to multi-agent.
- [ ] Outcome: Multi-agent design + an ADR on the coordination pattern.

**Day 9 — Build: Merchant mesh**
- [ ] Goal: Build the orchestrator + 2 specialists (catalog, pricing/eligibility).
- [ ] Outcome: A 3-agent mesh that handles a cart request internally.

**Day 10 — Discussion: A2A boundary**
- [ ] Goal: Design the buyer↔merchant handshake — signed Agent Cards, failure/retry, trace propagation, injection defense.
- [ ] Outcome: A2A interface design + the Agent Card spec (= your marketplace listing artifact).

**Day 11 — Build: Buyer agent + A2A round trip**
- [ ] Goal: Build a thin buyer agent and one signed A2A round trip into the mesh.
- [ ] Outcome: Buyer agent → A2A → mesh works, with a trace across the hop.

**Day 12 — Discussion: AP2 payments + (conceptual) credit**
- [ ] Goal: Design the Intent→Cart→Payment mandate flow; sketch the conceptual credit/financing branch.
- [ ] Outcome: Mandate flow design + a stubbed credit-agent diagram (narrated, not built).

**Day 13 — Build: AP2 mandates**
- [ ] Goal: Implement mandate creation, verification, and scope enforcement; mock settlement.
- [ ] Outcome: A purchase completes via signed mandates; an out-of-scope attempt is rejected.

**Day 14 — Integrate + Articulate**
- [ ] Goal: Integrate the full commerce loop; write ADRs; record articulation; finalize packaging.
- [ ] Outcome: Week-2 DoD met (buyer → A2A → mesh → AP2 → settled cart, one trace) + Agent Card & pricing hypothesis.

---

## Week 3 — Infra → Monitoring → Governance + Show-and-Tell

**Day 15 — Discussion: Infra hardening & lifecycle**
- [ ] Goal: Plan Agent Engine deployment, scaling, prompt/version registry, eval suite, regression gates.
- [ ] Outcome: Deployment + lifecycle plan + eval suite design (trajectory + mandate-scope).

**Day 16 — Build: Deploy + eval**
- [ ] Goal: Deploy to Agent Engine; stand up the eval suite in CI.
- [ ] Outcome: Counter runs on the managed runtime; eval suite produces scores + a regression gate.

**Day 17 — Discussion: Monitoring + Responsible AI / MRM**
- [ ] Goal: Design observability, "Know Your Agent" identity/fraud, guardrails, audit log; walk the conceptual credit MRM (SR 11-7, explainability, fairness).
- [ ] Outcome: Observability + governance design + the MRM talking-track.

**Day 18 — Build: Monitoring + governance**
- [ ] Goal: Wire OTel traces end-to-end, the audit log from signed mandates, one live guardrail, the trust panel.
- [ ] Outcome: A full trace + audit trail in the console; a guardrail blocks an out-of-scope purchase live.

**Day 19 — Discussion: Capstone review + GTM**
- [ ] Goal: Dry-run the demo; hostile review-board Q&A; lock GTM (platform-first → merchants), pricing, wedge.
- [ ] Outcome: Tightened demo script + finalized GTM/pitch + distribution fan-out sequence.

**Day 20 — Build/Polish: Demo + listing**
- [ ] Goal: Polish the demo path; draft the Cloud Marketplace listing; record a demo video.
- [ ] Outcome: A clean 10-min demo + a marketplace listing draft + a recorded video.

**Day 21 — Show-and-Tell**
- [ ] Goal: Run the full show-and-tell; capture feedback; finalize the story.
- [ ] Outcome: Live demo delivered end-to-end + governance scorecard + a case-study one-pager.

---

### The arc in one line
Week 1 = a merchant becomes agent-readable · Week 2 = a buyer agent can transact safely · Week 3 = with trust, audit, and a story you can sell.
