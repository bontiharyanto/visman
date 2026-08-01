# VisMan v2.1 — Roadmap Planning

**Target Release**: Q2 2026 (June 2026)  
**Theme**: **AI-First Automation & Predictive Operations**  
**Baseline**: v2.0 (Copilot Bot + Voice Kiosk + Native Mobile)

---

## 🎯 Vision

v2.1 fokus pada **automation intelligence** dan **predictive operations**. Setelah v2.0 memperkenalkan channel-based AI (chatbot, voice, mobile), v2.1 memasukkan **agentic AI** yang bisa mengambil tindakan proaktif, membuat prediksi berbasis ML, dan mengoptimalkan operasional real-time.

---

## 📋 Executive Summary

| Category | v2.0 (current) | v2.1 (target) |
|----------|----------------|---------------|
| **AI Interaction** | Reactive (bot menjawab) | Agentic (bot mengambil aksi) |
| **Predictive** | Basic (anomaly rules) | ML-based (forecast + risk score) |
| **Automation** | Manual triggers | Auto-orchestrate multi-step |
| **Integrations** | Teams, WhatsApp | +Slack, +ServiceNow, +Zoom |
| **Compliance** | Manual DPIA | Auto-DPIA + auto-audit |
| **Deployment** | Manual per-env | GitOps + auto-promotion |

---

## 🌟 v2.1 Features (11 Epics)

### Epic 1: **Agentic AI Assistant (Copilot Agent)** — 🎯 Flagship — 🟢 In Progress

> 📘 **Blueprint tersedia**: [`docs/COPILOT_AGENT.md`](./COPILOT_AGENT.md) (v1.0 spec, ready for Sprint 1 implementation).
> 🔀 **Migration guide**: [`docs/COPILOT_BOT.md § 15`](./COPILOT_BOT.md#15-migration-to-copilot-agent-v21).
> 🗃 **Tool catalog**: [`solutions/src/Workflows/README.md § v2.1 Agent Tool-Flows`](../solutions/src/Workflows/README.md#v21-agent-tool-flows).

**Problem**: v2.0 bot hanya menjawab pertanyaan. Butuh yang bisa **mengambil aksi**.

**Solution**: Upgrade Copilot Studio bot ke **Copilot Agent** (Azure AI Foundry) dengan:
- 🤖 **Tool calling** — Bot bisa call Power Automate flows sebagai tools
- 🧠 **Function calling** — Bot bisa modify Dataverse records (create visit, approve, blacklist)
- 🎯 **Multi-step orchestration** — "Book visit tomorrow 10AM for 5 people from Acme with Alice" → satu prompt, complete workflow
- 🔒 **Guardrails** — Approval loop untuk destructive actions
- 📊 **Feedback loop** — Human-in-the-loop reinforcement learning

**Deliverables**:
- ✅ [`docs/COPILOT_AGENT.md`](./COPILOT_AGENT.md) — blueprint v1.0 (Aug 2026)
- 🚧 12 new tool-flows (F35–F46) — [catalog listed](../solutions/src/Workflows/README.md#v21-agent-tool-flows), JSON skeleton pending
- 🚧 `visman_agent_action_log` + `visman_agent_plan_cache` tables — entity source pending
- ✅ [`docs/COPILOT_BOT.md § 15`](./COPILOT_BOT.md#15-migration-to-copilot-agent-v21) — migration guide (Aug 2026)

**Effort**: 4 weeks | **Team**: 2 devs + 1 AI engineer

**Progress Tracker (Sprint 1 v2.1)**:

| Task | Status |
|---|---|
| Blueprint document | ✅ Done |
| Tool catalog defined (F35–F46) | ✅ Done |
| Migration guide (v2.0 → v2.1) | ✅ Done |
| Root README updated with v2.1 link | ✅ Done |
| Entity source (`visman_agent_action_log`, `visman_agent_plan_cache`) | 🚧 Next |
| 12 flow JSON skeletons (F35–F46) | 🚧 Next |
| Azure AI Foundry Agent runtime provisioning | 🚧 Next |
| Planner prompt v1 + golden set (200 cases) | 🚧 Next |
| Guardrail tests + red team suite | 🚧 Next |
| Canary feature flag infrastructure | 🚧 Next |

---

### Epic 2: **Predictive Visitor Analytics (ML)**

**Features**:
- **Visit Volume Forecasting** — Predict tomorrow/next-week visitor count per building using Azure ML
- **No-Show Prediction** — Score pre-registered visitors (probability of no-show) → auto-remind at right time
- **Anomaly ML Detection** — Replace static rules with Azure Anomaly Detector time-series ML
- **Repeat Visitor Insights** — Cluster visitors by pattern (frequent, one-time, seasonal)
- **Host Workload Prediction** — Balance meeting load across departments

**Deliverables**:
- Azure ML workspace + trained models
- `docs/PREDICTIVE_ANALYTICS.md`
- 4 new flows (F47-F50)
- Power BI page: **Predictions** with forecast charts

**Effort**: 5 weeks | **Team**: 1 data scientist + 1 dev

---

### Epic 3: **Multi-Building & Multi-Tenant**

v2.0 assumed single building. v2.1 adds:

- 🏢 **Multi-building support** — Same solution, multiple physical locations
- 🏙️ **Multi-tenant SaaS mode** — Isolate data by tenant (untuk B2B customers)
- 🌐 **Geo-aware routing** — Visitor scan QR → auto-route to nearest kiosk
- 🎨 **Per-building branding** — Custom logo, colors, welcome message

**Deliverables**:
- New tables: `visman_building`, `visman_tenant`, `visman_building_config`
- Migration guide from v2.0 → v2.1 multi-building
- `docs/MULTI_BUILDING.md`
- Portal + apps updated dengan building selector

**Effort**: 3 weeks | **Team**: 2 devs

---

### Epic 4: **Integration Marketplace**

Ekspansi ekosistem integrasi:

| Integration | Use Case | Effort |
|-------------|----------|--------|
| **ServiceNow** | Visitor request → incident/ticket sync | 1 wk |
| **Slack** | Notify hosts (as alternative to Teams) | 3 days |
| **Zoom / Google Meet** | Auto-create meeting for scheduled visits | 1 wk |
| **Okta / Auth0** | SSO for portal users | 1 wk |
| **Salesforce** | Sync contact data + opportunity linkage | 2 wks |
| **Microsoft Bookings** | Meeting-room reservation integration | 1 wk |
| **SAP SuccessFactors** | HR employee sync for host directory | 2 wks |
| **DocuSign** | E-sign NDAs at check-in | 1 wk |

**Deliverables**:
- `docs/INTEGRATIONS_MARKETPLACE.md`
- Custom connectors (or Power Automate templates) for each
- Integration test harness

**Effort**: 8 weeks (parallel) | **Team**: 3 devs

---

### Epic 5: **Compliance & Privacy Automation**

**Auto-DPIA (Data Protection Impact Assessment)**:
- Scan solution for personal data touchpoints → auto-generate DPIA report
- Track data flows visually (data-flow diagram auto-generated)

**Auto-Consent Renewal**:
- Detect expired consent (>1 year) → auto-notify visitor for re-consent
- Track opt-in/opt-out per data category (marketing, biometric, analytics)

**Right-to-be-Forgotten Automation**:
- Portal button "Delete my data" → orchestrate deletion across all tables + logs
- Provide **certificate of deletion** (PDF, timestamped)

**Audit Log Enrichment**:
- Every action tagged with **regulation reference** (UU PDP art. X, GDPR art. Y)
- Auto-summary for regulator inquiries

**Deliverables**:
- `docs/COMPLIANCE_AUTOMATION.md`
- Flows F51-F56
- New table `visman_dpia_report`, `visman_data_flow`
- Portal page for self-service data rights

**Effort**: 4 weeks | **Team**: 1 dev + legal review

---

### Epic 6: **Advanced Access Control**

**Zero Trust Access**:
- Continuous verification (bukan sekali di check-in)
- Device attestation untuk kiosk (Windows Hello attest)
- IP allowlist + geo-fence

**Time-based Access**:
- Badge valid hanya untuk jam-specific (misal 9AM-5PM)
- Auto-lock badge outside hours
- Auto-alert jika visitor terdeteksi setelah check-out (via wifi beacon + camera)

**Escort Enforcement**:
- Track visitor location via BLE beacons
- Alert jika visitor jauh dari escort >5 min
- Auto-notify security team

**Deliverables**:
- `docs/ZERO_TRUST_ACCESS.md`
- Integration dengan Cisco Meraki / Aruba WiFi
- Native mobile app (v2.0) — background tracking module
- 3 new flows

**Effort**: 5 weeks | **Team**: 2 devs + 1 security engineer

---

### Epic 7: **Real-time Dashboard (Web + Wall Display)**

**Wall Display for Reception**:
- 55-inch TV di lobby menampilkan real-time metrics
- Auto-rotate views (current visitors, upcoming, security status)
- Discreet mode (tidak show sensitive names in public area)

**Live Ops Dashboard (Web)**:
- Ganti Power BI dashboard dengan **live SignalR-based web app**
- Sub-second latency untuk operational metrics
- Interactive drill-down

**Deliverables**:
- `docs/REAL_TIME_DASHBOARD.md`
- New app: `visman_WallDisplay` (Canvas App full-screen mode)
- Azure SignalR service setup
- CI/CD for web app

**Effort**: 4 weeks | **Team**: 2 devs (1 front-end)

---

### Epic 8: **Advanced Kiosk (v2.0 Kiosk → v2.1 Kiosk+)**

**Additions**:
- **Multi-modal check-in** — Combine face + fingerprint + PIN untuk high-security zones
- **Health screening integration** — Symptom questionnaire + optional thermal scan (partner hardware)
- **Digital NDA signing** — Touch-screen signature capture + DocuSign backend
- **AI receptionist avatar** — 3D avatar TTS response (using Azure Neural Voice)
- **Payment integration** — Accept visitor fees (contractors, retail) via Stripe

**Deliverables**:
- Updated `docs/POWER_APPS_KIOSK.md`
- New Canvas App screens
- Hardware compatibility matrix (thermal cameras, fingerprint readers, EMV terminals)

**Effort**: 6 weeks | **Team**: 2 devs

---

### Epic 9: **Emergency & Crisis Management**

**Emergency Muster Report**:
- Fire alarm triggers → generate real-time headcount by building
- Kirim ke tim keamanan + safety officer via SMS
- Include visitor emergency contacts

**Crisis Communication**:
- Push notification ke semua visitor mobile app (v2.0)
- Voice broadcast via kiosk speaker
- SMS fallback

**Post-Incident Reporting**:
- Auto-generate incident report from timeline of events
- Include face-recognition audit trail

**Deliverables**:
- `docs/EMERGENCY_MANAGEMENT.md`
- 5 new flows
- Integration dengan fire panel (Modbus/BACnet — hardware dependent)

**Effort**: 4 weeks | **Team**: 2 devs

---

### Epic 10: **Cost Optimization & FinOps**

**Cost Dashboard**:
- Track spending: Power Platform licenses, Azure services (OpenAI, Face, Speech), storage, print
- Per-tenant cost allocation (multi-tenant)
- Cost anomaly alerts (sudden LLM cost spike)

**LLM Cost Optimization**:
- Auto-route between GPT-4o (complex) vs GPT-4o-mini (simple) based on query complexity
- Response caching for FAQ (reduce redundant LLM calls)
- Batch processing for non-urgent queries

**Storage Tiering**:
- Move face embeddings >90 days to cool storage
- Archive logs >2 years to Azure Archive (cheap)

**Deliverables**:
- `docs/FINOPS.md`
- New Power BI page: **Cost & FinOps**
- 2 new flows (F57-F58)

**Effort**: 3 weeks | **Team**: 1 dev + finance stakeholder

---

### Epic 11: **Developer Experience (DX) Enhancements**

**Documentation Portal**:
- Doc portal Docusaurus site di GitHub Pages
- API reference (generated from flow schemas)
- Interactive tutorials
- Video walkthrough embed

**Developer Sandbox**:
- One-click deploy to Power Platform trial tenant
- Seed data generator (fake visitors, hosts, blacklist)
- Reset environment script

**Contribution Guide**:
- CONTRIBUTING.md rewrite
- Automated PR template checklists
- Weekly office hours untuk community devs

**Deliverables**:
- `docs/portal/` — Docusaurus source
- GitHub Pages deploy pipeline
- CONTRIBUTING.md v2

**Effort**: 3 weeks | **Team**: 1 dev + tech writer

---

## 📅 Timeline (5-month sprint)

```
Month 1 (Aug 2026): Foundation & Multi-building
  ├── Epic 3: Multi-building + Multi-tenant  ████████
  ├── Epic 11: Developer Experience          ████
  └── Epic 5: Compliance Automation (start)  ████

Month 2 (Sep 2026): AI Foundation
  ├── Epic 1: Agentic AI Assistant (start)   ████████
  ├── Epic 2: Predictive Analytics (start)   ████████
  └── Epic 5: Compliance Automation (finish) ████

Month 3 (Oct 2026): Integrations & Security
  ├── Epic 1: Agentic AI (finish)            ████
  ├── Epic 4: Integration Marketplace        ████████
  └── Epic 6: Zero Trust Access (start)      ████

Month 4 (Nov 2026): Advanced Features
  ├── Epic 2: Predictive Analytics (finish)  ████
  ├── Epic 6: Zero Trust (finish)            ████
  ├── Epic 8: Advanced Kiosk                 ████████
  └── Epic 9: Emergency Mgmt (start)         ████

Month 5 (Dec 2026): Polish & Launch Prep
  ├── Epic 7: Real-time Dashboard            ████████
  ├── Epic 9: Emergency Mgmt (finish)        ████
  ├── Epic 10: FinOps                        ████
  └── UAT + Documentation                    ████
```

---

## 🎯 Success Metrics (KPIs)

### Business

| Metric | v2.0 baseline | v2.1 target |
|--------|---------------|-------------|
| Time to check-in (avg) | 45 sec | **20 sec** (via kiosk+face) |
| Reception staff needed / lobby | 1.5 FTE | **0.5 FTE** (self-service) |
| Bot deflection rate | 60% | **85%** (agentic actions) |
| No-show rate | 15% | **8%** (predictive reminders) |
| Compliance audit prep time | 8 hrs | **30 min** (auto-DPIA) |

### Technical

| Metric | v2.0 | v2.1 target |
|--------|------|-------------|
| API response time (p95) | 800ms | **300ms** |
| App load time | 3.2s | **1.5s** (optimizations) |
| LLM cost per session | $0.08 | **$0.03** (routing + cache) |
| Deploy time (Dev→Prod) | 40 min | **15 min** (GitOps) |
| Test coverage | 40% | **80%** |

### Ecosystem

- **10+ integrations** live (from 2 in v2.0)
- **3+ community contributors** (from 1)
- **1000+ GitHub stars** (aspirational)
- **5+ customer case studies** published

---

## 💰 Budget Estimate

| Category | Cost (USD/mo, 1000 visitors/day) |
|----------|----------------------------------|
| Power Platform licenses (Premium x30) | $600 |
| Azure OpenAI (GPT-4o + mini blended) | $180 |
| Azure Face API | $30 |
| Azure Speech Service | $50 |
| Azure ML (predictive) | $200 |
| Azure SignalR | $40 |
| Azure Notification Hub | $10 |
| Universal Print | $50 |
| Azure Storage + Archive | $30 |
| **Total** | **~$1,190/mo** |

**Enterprise scale (10,000 visitors/day)**: ~$4,500/mo (near-linear scaling).

**Comparison**: Commercial visitor mgmt SaaS (Envoy, iLobby) $2,000-8,000/mo for similar scale + fewer features.

---

## ⚠️ Risks & Mitigation

| Risk | Impact | Mitigation |
|------|--------|------------|
| Agentic AI misuse (unauthorized actions) | High | Multi-layer approval gates + audit trail + capability restrictions |
| ML model bias in predictions | Medium | Regular fairness audits + explainable AI dashboard |
| Integration API changes | Medium | Version pinning + fallback graceful degradation |
| Multi-tenant data leak | Critical | Strict RLS + separate app instances per tenant option |
| Increased LLM costs | Medium | Cost monitoring + auto-throttle + model routing |
| Hardware supply chain (kiosk sensors) | Low | Multi-vendor certification (2+ options each) |

---

## 🚀 Post-v2.1 Vision (v3.0+)

- **AR/VR wayfinding** — Visitor sees AR arrows on phone showing path to host
- **Autonomous kiosks** — Kiosk robot roams lobby to greet
- **Blockchain badge** — Non-fungible badge for cross-org identity portability
- **Ambient intelligence** — Smart building integration (HVAC, lighting per occupancy)
- **Federated learning** — Face recognition models improve without sharing biometric data

---

## 🤝 How to Contribute

Interested in any epic? See [CONTRIBUTING.md](../CONTRIBUTING.md).

- **v2.1 kickoff**: Kick-off meeting scheduled for **early August 2026**
- **Community channel**: GitHub Discussions
- **Bounty program**: Selected features have bounties (see individual epic notes on GitHub Issues)

---

## 📚 References

- [v2.0 Release Notes](./RELEASE_NOTES_v2.0.md)
- [v1.2 Blueprint](./docs/) (base for v2.0 → v2.1 diff)
- [Azure AI Foundry](https://learn.microsoft.com/azure/ai-foundry/)
- [Copilot Studio Agents](https://learn.microsoft.com/microsoft-copilot-studio/authoring-agents-overview)

---

**Last updated**: 1 August 2026  
**Status**: Draft — pending stakeholder review  
**Approvers**: Product Owner, Solution Architect, Security Lead
