# 06 · What We Must Build – the PHA Backend

> Part of the [PHA Backend Analysis](README.md). The FHIR server stores clinical data; everything below is new. Organised as services (logical modules – start as a modular monolith, split later where load demands, e.g. wearable ingestion and agent runtime).
> Auth/IAM is excluded. Services assume a verified caller identity (JWT `sub`) and a resolved `patient_id`.

## 1. Service map

```
 Flutter app ──► [A] API gateway / BFF ─┬─► [B] Conversation & Agent service ─► LLMs, guardrails, memory, tools (fhir-mcp)
                                        ├─► [C] Health-record service  ──────► FHIR server, object store, OCR/LLM extraction, search index
                                        ├─► [D] Integration hub (EMR/ABHA/MyChart/NHS/EU) ─► external FHIR/HL7/ABDM
                                        ├─► [E] Wearable service ─► TSDB ─► aggregates → FHIR
                                        ├─► [F] Wellness service (habits, diet, sleep, scores)
                                        ├─► [G] Care marketplace (doctors, booking, consult, hospitals)
                                        ├─► [H] Pharmacy service
                                        ├─► [I] Coverage service
                                        ├─► [J] Clinical rules service (dosing, DDI, immunization, growth)
                                        ├─► [K] Notification & scheduler
                                        └─► [L] Platform: consent, audit, config, search, media, jobs
```

## 2. Services in detail

### [A] API gateway / BFF
- App-facing REST (JSON, not FHIR) tailored to screens; SSE/WebSocket for chat streaming and A2UI messages.
- Resolves `patient_id` (via FHIR `GET /patients/me`, cached) and delegation (family). Rate limiting, request validation, pagination, i18n/unit formatting by region.
- Generated typed client for the FHIR server from `/openapi.json`; retry/back-off; circuit breaker; per-request correlation id propagated to FHIR/audit.
- **Does not** expose FHIR passthrough to the app.

### [B] Conversation & agent service
| Component | Notes |
|---|---|
| Conversation store | sessions, messages, agent badge, safety verdict, A2UI payload, attachments, feedback, "New Topic" |
| Orchestrator | the README's LangGraph / Deep-Agents multi-agent design: Data & Sleep Coach, Lab & Biomarker, Medication Safety, Nutrition, Pediatric/Family, FHIR Ingestion, Care Navigator |
| Tools | FHIR read tools (patient summary, labs trend, meds, conditions…), terminology tools, rules-service tools (dose, DDI), booking tools; **write tools only via confirmation (HITL)** |
| Guardrails | pre-LLM emergency/self-harm detector (rule + classifier), NeMo-style input/output rails, "not a diagnosis" policy, region emergency numbers |
| A2UI | server builds `createSurface/updateComponents` messages (as in `pha_a2ui_surfaces.dart`); action callbacks `confirm_fhir_save`, `open_sleep_tab`, `call_emergency`, plus new ones (book_slot, order_refill) |
| Memory | long-term memory (Mem0 per README) with PHI-minimisation and user-visible "forget" |
| Observability | traces, token/cost, safety incidents, eval datasets (needed for a medical product) |

### [C] Health-record service  (the heart of the vault)
| Capability | Details |
|---|---|
| Upload API | pre-signed upload → object store, MIME sniff, AV scan, page splitting |
| Extraction pipeline (async jobs) | OCR/VLM → structuring (LLM, schema-constrained) → terminology coding (call FHIR terminology `search`/`$lookup`) → unit canonicalisation → plausibility/reference-range checks → confidence → **draft** |
| Draft API | `GET/PATCH/DELETE /records/drafts/{id}`, state machine `uploading → extracting → pendingReview → saved | discarded | failed` |
| Commit | `POST /records/drafts/{id}/confirm` → FHIR writes (saga + idempotency + Provenance) → returns the saved record. Replaces the prototype's `POST /v1/fhir/confirm-write` |
| Read models | `GET /records` (filters: category, date, search text), `GET /records/{id}` (document + resources), trends `GET /records/trends?code=…` |
| Search | FTS/vector index over document text, titles, facility, analyte names (FHIR lacks `_text`) |
| Sharing | document-bundle builder, consent check, link/PDF export, audit |
| Dedup & merge | same report uploaded twice, same lab from two sources (identifier + date + code + value hash) |
| Data-quality | flag implausible values, unit mismatch, missing ranges, mark `entered-in-error` |

### [D] Integration hub (the "other EMRs → this EMR" idea)
| Source | What exists | Work |
|---|---|---|
| **Generic FHIR R4 servers / SMART-on-FHIR** (Epic MyChart, Cerner, etc.; Apple Health Records is HealthKit-based) | OAuth2 + FHIR R4 USCDI | SMART app registration, patient-mediated OAuth, resource pull, mapping to this server |
| **ABHA / ABDM (India)** | Health Information Exchange, consent manager, FHIR R4 profiles for documents | ABDM sandbox → production onboarding as HIU/HIP, consent request/approve flow, bundle decoding (document bundles) |
| **NHS (UK)** | NHS Login, GP Connect (not plain R4 – verify version), NHS App | Apply for access, map to R4 |
| **EU** | European Patient Summary (IPS-based FHIR), eHDSI | Country-by-country; start with IPS bundle import |
| **Uploaded FHIR/CDA/PDF** | – | parsers |
| Common services | – | identity matching (name/DOB/identifiers), reference rewriting, de-dup, `Provenance` per import, `Consent` capture, incremental sync (cursor), conflict policy (source of truth per field), error queue |

### [E] Wearable service
- Connectors: Apple HealthKit / Android Health Connect (via the app uploading batches), cloud APIs (Garmin, Fitbit, Oura, Withings, Dexcom/Libre CGM, Whoop…), BLE devices (cuff/oximeter/scale), or adopt **Open Wearables** as the hub.
- Pipeline: normalise → unit canonicalisation → de-dup → TSDB → aggregates/events → FHIR Observations (spot readings, daily/nightly aggregates) + `Device`/`DeviceUseStatement`.
- Device state (paired, battery, last sync, firmware, tokens) in PHA DB; Sync All/Pair/Disconnect endpoints; webhook receivers; backfill.
- Baselines & anomaly detection (28-day rolling, personal z-scores) → alert rules → [K].

### [F] Wellness service
Habits & reminders (schedule, completion, streaks, adaptive scaling) · weight/diet (meal log, hydration, macros, TDEE, plan generator, grocery list) · sleep analytics (regularity, debt, latency, coach insights, wind-down) · **Health Score** + pillars + recovery + stress + "Pulse Risk" (transparent formulas, versioned, explainable) · goals sync to FHIR `Goal`.

### [G] Care marketplace
Directory (reads FHIR `PractitionerRole/Schedule/Slot` + marketplace attributes: rating, reply time, verification, price, languages) · availability · **booking with lock** · on-demand dispatch (queue, matching, timeouts) · consult session (video, chat, files) · pre-visit summary generation · clinician hand-off tasks and responses · follow-ups · hospital finder (`Location?near`) and pre-registration · reviews/ratings · payments. A **clinician-side surface** (portal/app or EMR integration) is required for the doctor half of every flow.

### [H] Pharmacy service
Refill candidates (from FHIR meds + dispense history) · interactions via [J] · partner pharmacy API (inventory, price, substitution, order, status webhook, delivery tracking) · prescription validation/transfer · payment · mirrors state into `MedicationRequest/Dispense`, `SupplyRequest/Delivery`.

### [I] Coverage service
Policy capture (manual, card OCR, regional ID) → `Coverage` · eligibility adapters (X12 270/271, Da Vinci, NHCX/TPA, etc.) → `CoverageEligibilityResponse` · out-of-pocket estimator (benefits + prices) · claim/pre-auth submission and status → `Claim/ClaimResponse/ExplanationOfBenefit` · region scheme config.

### [J] Clinical rules service (deterministic, versioned, clinically reviewed)
| Module | Purpose |
|---|---|
| Dose calculator | paediatric paracetamol/ibuprofen by weight/age, max daily doses, guard rails |
| Drug-interaction / duplicate / allergy checker | needs a licensed/open DDI dataset + RxNorm normalisation; writes `DetectedIssue` |
| Immunization forecaster | CDSi / UIP-IAP / NHS schedules → `ImmunizationRecommendation` |
| Growth charts | WHO/CDC/IAP LMS → percentiles/z-scores |
| Reference ranges & flags | age/sex/pregnancy-aware ranges; `interpretation` |
| Red-flag triage rules | emergency escalation list per region |
Each module needs a medical owner, test suite with clinical cases, change control, and an "intended use / not a diagnosis" statement (regulatory: SaMD/CE/FDA/CDSCO depending on claims).

### [K] Notification & scheduler
Push (FCM/APNs), email, SMS/WhatsApp · user preferences/quiet hours/timezone · reminder scheduling (habits, meds, refills, appointments, vaccines) · alert routing & escalation · delivery receipts · templates per language.

### [L] Platform services
| Service | Notes |
|---|---|
| Consent | evaluate `Consent` + purpose-of-use before any outward share/agent read of sensitive data |
| Audit | `AuditEvent` per PHI access/write by backend & agents (+ PHA-side immutable log) |
| Config | region config (units, emergency numbers, schemes, schedules, sync sources), feature flags |
| Search | OpenSearch/pgvector index fed by ingestion + `_lastUpdated` poller |
| Media/doc store | object store, encryption, signed URLs, retention |
| Jobs/queues | ingestion, sync, OCR, reminders (Celery/Temporal/Redis Streams etc.) |
| FHIR poller / outbox consumer | change feed until G3 is solved |
| Data-subject requests | export & erase jobs |

## 3. PHA database (what it stores that FHIR should not)

| Domain | Tables (indicative) |
|---|---|
| Profile | `user_profile` (patient_id, region, language, elder_mode, notification prefs, onboarding state), `guardianship` |
| Conversation | `conversation`, `message`, `a2ui_event`, `feedback`, `safety_event` |
| Records | `upload`, `draft_record`, `draft_item`, `fhir_write_log` (saga steps/ids), `share_event` |
| Wellness | `habit`, `habit_schedule`, `habit_log`, `meal_log`, `hydration_log`, `meal_plan`, `grocery_item`, `score_snapshot`, `sleep_daily` |
| Devices | `device_connection`, `device_token` (encrypted), `sync_run`; **TSDB**: `metric_sample` |
| Care | `provider_profile` (rating, SLA, verified), `review`, `consult_request`, `consult_session`, `order` (pharmacy), `payment` |
| Platform | `consent_decision`, `audit_log`, `job`, `region_config` |

## 4. Proposed app-facing API (BFF) – by screen

Base `/v1`, JSON, patient resolved from token (or `X-Patient-Id` for delegated family access). *Indicative, not final.*

| Screen | Endpoints |
|---|---|
| Onboarding/profile | `GET/PUT /me/profile` · `POST /me/patient` (create/link FHIR Patient) · `GET /regions` · `POST /me/integrations/{abha|mychart|nhs|eu}/connect` · `DELETE /me` (erase request) |
| Ask PHA | `POST /chat/sessions` · `POST /chat/sessions/{id}/messages` (SSE stream) · `POST /chat/sessions/{id}/a2ui-actions` · `GET /home/summary` (hero: HR, sleep, score, state-bus chips) · `GET /health-score` |
| Manager | `GET/POST/PATCH /habits`, `POST /habits/{id}/complete`, `GET /habits/streaks` · `GET /nutrition/today`, `POST /nutrition/meals`, `POST /nutrition/hydration`, `GET /nutrition/plan`, `GET/PATCH /nutrition/grocery` · `GET /weight`, `POST /weight`, `GET/PUT /goals/weight` · `GET /sleep/week`, `GET /sleep/insights` · `GET/POST /family/members`, `GET /family/{id}/growth|immunizations|milestones`, `POST /family/{id}/fever-triage` |
| Video AI | `POST /video/sessions` (returns WebRTC/LiveKit token) · `POST /video/sessions/{id}/snapshot` · `POST /video/sessions/{id}/save` |
| Devices | `GET /devices` · `POST /devices/{type}/pair` · `DELETE /devices/{id}` · `POST /devices/sync` · `GET /devices/{id}` · `GET /vitals/series?metric=hr&range=24h` · `POST /wearables/batch` (HealthKit/Health Connect upload) |
| Records | `POST /records/uploads` · `GET /records/drafts/{id}` · `PATCH …` · `POST …/confirm` · `DELETE …` · `GET /records?category=&q=` · `GET /records/{id}` · `POST /records/sync/{source}` · `POST /records/{id}/share` |
| Doctors | `GET /doctors?specialty=&q=` · `GET /doctors/{id}/slots` · `POST /consults` (on-demand or slot) · `GET /consults/{id}` · `POST /consults/{id}/summary-preview` · `POST /consults/{id}/cancel` · `POST /reviews` |
| Hospitals | `GET /hospitals?lat=&lon=` · `POST /hospitals/{id}/registrations` |
| Pharmacy | `GET /pharmacy/refills` · `POST /pharmacy/refills/{id}/safety-check` · `POST /pharmacy/orders` · `GET /pharmacy/orders/{id}` |
| Insurance | `GET /coverage` · `POST /coverage` · `POST /coverage/check` · `GET /coverage/claims` |
| Emergency | `POST /emergency/events` (log) · `GET /regions/{code}/emergency` |
| Notifications | `GET/PUT /notification-preferences` · device token registration |

## 5. Cross-cutting engineering requirements

- **Security/privacy:** TLS, field-level encryption for tokens, per-tenant keys, PHI never in logs/telemetry (the profile modal promises "Zero Raw PHI in Telemetry"), regional data residency (India DPDP, EU GDPR, UK DSPT, US HIPAA), breach process, retention/erasure.
- **Reliability:** idempotent writes, retries with back-off, sagas for FHIR multi-step writes, outbox for events, dead-letter queues.
- **Observability:** correlation ids across app → BFF → FHIR; metrics for FHIR latency (its own rate limiter is Redis-backed – respect 429s).
- **Testing:** contract tests against the FHIR server (`/api/v1/validate/` for generated payloads), golden-file OCR/extraction tests, clinical test cases for rules, agent eval sets, load tests for wearable ingestion.
- **Regulatory:** decide intended-use claims early (wellness vs. clinical decision support) – it determines device-regulation scope for dosing/triage/DDI/emergency features.
