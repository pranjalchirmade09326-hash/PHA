# 08 · Roadmap, Risks & Open Questions

> Part of the [PHA Backend Analysis](README.md). A suggested build order driven by (a) how much the FHIR server already gives us and (b) what unblocks the most UI.

## 1. Suggested phases

### Phase 0 – Foundations (2–3 weeks)
- Decide **tenancy model** (G6) and **PHA org** structure; confirm how patient/practitioner/organization records are provisioned.
- Generate the typed FHIR client from `/openapi.json`; set up contract tests using `/api/v1/validate/`; agree identifier systems and the canonical-unit table ([07](07-data-contracts-and-examples.md)).
- PHA platform skeleton: BFF, PHA DB, object store, job queue, config/region service, audit + consent stubs, observability.
- Terminology readiness: verify LOINC/RxNorm/SNOMED/ICD loaded in the target environment; load **CVX**; define specialty & record-category value sets.
- Raise with FHIR team: G1 (transaction), G2 (binary), G3 (events) – start discussion now, they are long-lead.

### Phase 1 – Records vault MVP (the core, mostly FHIR-backed)
- Patient creation/link, profile & region settings.
- Upload → OCR/LLM extraction → review → confirm (saga writes: DocumentReference, DiagnosticReport, Observation, MedicationStatement/Request, Immunization, Condition, Provenance).
- Vault list/detail/filters/search, units by region, "Ask AI about this report".
- Audit events; consent capture for uploads.
- **Exit criteria:** a real lab PDF becomes valid, coded, queryable FHIR data with provenance; retry-safe; deletable.

### Phase 2 – Ask PHA with real patient context
- Conversation service, guardrails + emergency short-circuit, A2UI, memory.
- FHIR read tools (patient summary aggregator), lab trend interpretation, medication list; HITL save cards.
- Health Score v1 (transparent formula) from whatever data exists.
- **DDI engine** (decide build/buy) before enabling "medication safety" answers.

### Phase 3 – Devices & Manager
- Wearable hub (start with HealthKit/Health Connect + 1–2 cloud vendors or Open Wearables), TSDB, FHIR aggregates, baselines/alerts.
- Habits/reminders/notifications, weight & goals, meal log + food DB, sleep analytics.

### Phase 4 – Care network
- Doctor directory & marketplace attributes, scheduled booking with lock, pre-visit summary, async clinician review, consult video, clinician-side surface, payments.
- Hospital finder + registration/document bundle.

### Phase 5 – Pharmacy, insurance, regional integrations, family
- Pharmacy partner integration, refill logic; coverage + eligibility adapters; claims.
- Regional record sync: start with one (suggest the market of first launch – ABDM or SMART-on-FHIR US) then add others.
- Family/proxy access (needs IAM delegation) + paediatric rules (dose calculator, immunization forecaster, growth charts) with clinical sign-off.

> Phases 3–5 can run partly in parallel with separate squads once Phase 0–1 platform pieces exist.

## 2. Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| No transaction Bundle → partial writes / duplicates | High | High | Saga + idempotent identifiers + reconciliation job; push G1 to FHIR team |
| Tenancy model not decided → rework of directory, sharing, import | High | High | Decide in Phase 0 |
| OCR/LLM extraction errors written to a medical record | Medium | **Very high** | HITL confirm, confidence thresholds, plausibility checks, Provenance, `entered-in-error` workflow, golden-set evals |
| Clinical-rule errors (dosing, interactions, emergency) | Low–Med | **Very high** | Deterministic, reviewed, versioned rules; no LLM-generated doses; clinical advisory sign-off; regulatory assessment |
| Wearable volume overwhelms FHIR (Observation-per-sample) | High if unmanaged | High | TSDB + aggregates policy |
| Unit conversion bugs (mg/dL ↔ mmol/L) | Medium | High | Canonical units, single conversion module, tests |
| Third-party integrations (ABDM/NHS/payers/pharmacy) slower than expected | High | Medium | Start approvals early; abstraction layer; one region first |
| Hospital/doctor onboarding (org-scoped data) | Medium | Medium | Provide onboarding tooling to create Organization/Practitioner/Schedule in the PHA org |
| Privacy/regulatory (HIPAA, DPDP, GDPR, NHS) and data residency | Medium | High | Early DPIA, region-pinned deployments, minimal PHI in logs/LLM prompts, BAAs/DPAs with model vendors |
| FHIR server docs/behaviour drift (several docs are stale) | Medium | Low | Treat `/metadata` + `/openapi.json` as truth; contract tests in CI |
| No event feed → stale UI after external writes | Medium | Medium | Poller now; webhooks/CDC from FHIR later |

## 3. Open questions (need an owner)

| # | Question | Owner (suggested) | Blocks |
|---|---|---|---|
| Q1 | Tenancy: single PHA org vs per-hospital orgs vs cross-org grants? (G6) | FHIR + IAM + product | directory, sharing, import |
| Q2 | Will the FHIR team add transaction Bundles, Binary, webhooks/CDC, versioning (G1–G4)? Timeline? | FHIR team | Phase 1 design (workaround vs native) |
| Q3 | How is doctor/hospital data provisioned — who creates Practitioner/Organization/Schedule/Slot records and keeps them current? | Product + FHIR team | Care tab |
| Q4 | Are the doctors an external marketplace (their own EMR/availability) or in-house clinicians using our tooling? | Product | integration vs. clinician app |
| Q5 | Which launch region(s)? (drives ABDM vs SMART/US vs NHS vs EU work, codes, units, legal) | Product | Phase 5 order |
| Q6 | Medical-device / SaMD positioning of dosing, triage, DDI, risk scores? | Regulatory/clinical | scope of rules service |
| Q7 | How strict are terminology field bindings on write — will an unmapped/odd code be rejected? | FHIR team | ingestion fallback design |
| Q8 | Is `_lastUpdated` sortable on all resources we will poll? Expected rate limits (Redis limiter) for the PHA service identity? | FHIR team | poller design |
| Q9 | Data retention & erasure policy given hard-delete-only and append-only AuditEvent | Compliance | G15 |
| Q10 | Build vs adopt: Open Wearables, a DDI dataset, an OCR/VLM vendor, an agent runtime, a video SDK | Tech leads | estimates |
| Q11 | Where do proxy/guardian permissions live (IAM claims vs PHA table)? | IAM + PHA | Family care |
| Q12 | What clinical sign-off exists for the numbers in the UI (health score formula, fever doses, targets)? | Clinical lead | trust |

## 4. Definition of done for "backend ready for the current UI"

1. Every screen in [02](02-ui-feature-inventory.md) is backed by a real endpoint (no `PhaStaticData`).
2. All clinical data is written to / read from the FHIR server using the contracts in [07](07-data-contracts-and-examples.md) and passes `/api/v1/validate/`.
3. Each gap in [05](05-fhir-server-gaps.md) has either a shipped workaround or an accepted FHIR-team ticket.
4. Safety: emergency path, HITL writes, consent, audit and provenance verified end-to-end.
5. Load: wearable ingestion and chat meet agreed SLOs without writing raw time-series into FHIR.
