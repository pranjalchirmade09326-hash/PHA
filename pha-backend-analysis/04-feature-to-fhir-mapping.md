# 04 · Feature → FHIR Server Mapping (screen by screen)

> Part of the [PHA Backend Analysis](README.md). For every feature in [02](02-ui-feature-inventory.md): what to call on the FHIR server, what is missing, and what the PHA backend must add. Marks: ✅ use · 🟡 use + workaround · 🔴 missing · 🟣 PHA-only (see [01 §3](01-architecture-and-scope.md)).
> `{FHIR}` = `/api/fhir/v1`. LOINC/RxNorm/CVX codes quoted here come from the prototype or from memory – **verify each with `POST /api/v1/terminology/lookup` before shipping.**

## Contents
1. [Onboarding & profile](#1-onboarding--profile)
2. [Ask PHA (chat/agents)](#2-ask-pha)
3. [Manager – Reminders / habits](#3-manager--reminders--habits)
4. [Manager – Weight & Diet](#4-manager--weight--diet)
5. [Manager – Sleep](#5-manager--sleep)
6. [Manager – Family care](#6-manager--family-care)
7. [Video AI](#7-video-ai)
8. [Devices / wearables](#8-devices--wearables)
9. [Care – Records vault](#9-care--records-vault-core)
10. [Care – Doctors & consults](#10-care--doctors--consults)
11. [Care – Hospitals](#11-care--hospitals)
12. [Care – Pharmacy](#12-care--pharmacy)
13. [Care – Insurance](#13-care--insurance)
14. [Cross-cutting](#14-cross-cutting)
15. [Summary matrix](#15-summary-matrix)

---

## 1. Onboarding & profile

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Create the patient's clinical identity at sign-up | `POST {FHIR}/patients?link_me=true` (self-signup, links caller's `sub`) – or create then `PUT /patients/{id}/user` | ✅ | Called by PHA backend right after IAM sign-up with name, telecom (phone/email), `address.country`, birthDate, gender. Handle 422 if already linked. |
| Look up my record | `GET {FHIR}/patients/me` | ✅ | Cache `patient_id` in the session/profile. |
| ABHA / NHS number / MRN identifiers | `Patient.identifier` (`system` per scheme: ABHA number, NHS number, passport, national id) – search `GET /patients?identifier=system|value` | ✅ | Identifier system URIs to be agreed (ABHA: `https://healthid.ndhm.gov.in`, NHS: `https://fhir.nhs.uk/Id/nhs-number` *(verify)*). |
| Region (US/IN/UK/EU), Elder Mode, language | – | 🟣 | Profile/preferences table. Region may default from `Patient.address.country`; `Patient.communication` can hold language. |
| Connect wearable (toggle) | see [Devices](#8-devices--wearables) | 🟣/✅ | OAuth/SDK flow, not FHIR. |
| Link regional Health ID (ABHA/MyChart/NHS/EU) | consent recorded as `Consent`; identifiers on `Patient` | 🟡 | **Integration adapter** + consent artefacts per scheme (e.g. ABDM consent manager). See [06 §Integrations](06-pha-backend-build-scope.md). |
| Guest mode | none | 🟣 | Guest must have **no** FHIR data; backend either rejects clinical calls or runs an ephemeral sandbox. |
| Delete my account / data | `DELETE` per resource | 🟡 | No compartment delete → PHA "erase patient" job enumerates `GET /{type}?patient={id}` for every type (+ `Provenance`/`AuditEvent` policy). |

## 2. Ask PHA

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Conversation, sessions, "New Topic", agent badges | – | 🟣 | Conversation store (messages, agent used, safety verdict, A2UI payloads). Do **not** use `Communication` for chat – volume, schema and privacy reasons. |
| Patient context for the agent (meds, conditions, allergies, latest labs/vitals, immunizations, family history, goals) | Read tools: `GET /conditions?patient=&clinical-status=active`, `/allergy-intolerances?patient=`, `/medication-requests?patient=&status=active`, `/medication-statements?patient=&status=active`, `/observations?patient=&category=…&_sort=-date&_count=…`, `/immunizations?patient=`, `/family-member-histories?patient=`, `/goals?patient=`, `/care-plans?patient=` | ✅ | Build a **patient-summary aggregator** (parallel searches, no `$everything`), expose to the agents as tools (the repo's "OpenAPI = MCP contract" makes a `fhir-mcp` wrapper easy). Cache with `_lastUpdated` invalidation. |
| Interpret lab results ("Lipid panel", LDL down 12 mg/dL over 6 months) | `GET /observations?patient=&code=2089-1,13457-7&_sort=date` (trend), `DiagnosticReport?patient=&category=LAB&_include=DiagnosticReport:result` | ✅ | Trend computation, reference-range logic, explanation prompts. Remember unit-as-written search (§[03 §3](03-fhir-server-capabilities.md)). |
| Medication safety / interaction check | Active meds from `MedicationRequest`/`MedicationStatement`; result may be stored as `DetectedIssue` | 🔴 (engine) | **No interaction knowledge** in FHIR (`MedicationKnowledge` can store monographs but nothing computes). Need a DDI dataset/API (NLM's RxNav interaction API was retired in 2024 *(verify)*; options: commercial DB, open datasets) + RxNorm normalisation. Server RxNorm has names only (no relationships) → ingredient/brand mapping must come from elsewhere. |
| "Save to Health Record" A2UI card (human-in-the-loop) | Writes after confirmation – see [§9](#9-care--records-vault-core) | 🟡 | Draft → review → commit pipeline; **no transaction Bundle** → saga. |
| Emergency short-circuit | Optional audit: `Flag` / `AuditEvent` / `Communication` | 🟣 | Rule/guardrail layer (NeMo-style) *before* the LLM; regional emergency numbers from region config; log event; never blocks on FHIR. |
| Health Score (88) + 4 pillars, recovery, stress, "Pulse Risk" | optional: `RiskAssessment` for risk, `Observation` (custom code) for daily score | 🟣 | Analytics service computing scores from wearable + diet + sleep + habits vs a 28-day rolling baseline. Derived and regenerable → keep in PHA DB; publish to FHIR only if clinicians need it (then as `Observation`/`RiskAssessment` with a local code system). |
| Long-term memory ("Memory: Active") | – | 🟣 | Memory store (e.g. Mem0 per README) holding preferences/facts; **PHI minimisation** – prefer pointers to FHIR over copies. |
| Voice input | – | 🟣 | Browser/on-device STT is enough; server STT optional. |
| "Ask Human Doctor →" | `Task` (code = clinician-review, `focus` = chat summary `DocumentReference`/`Composition`, `for` = patient, `owner` = practitioner) + `Communication` | 🟡 | Link into Care/consult flow ([§10](#10-care--doctors--consults)). |
| Attach record in chat | same as ingestion | 🟡 | see §9 |
| Quick actions / prompt chips | – | 🟣 | static config (or personalised suggestions). |
| Disclaimer, "Safety Verified" badge | – | 🟣 | Output-guard verdict stored with the message. |
| Audit of AI access to PHI | `AuditEvent` (append-only) | ✅ | Write one per agent tool call touching PHI (see [06 §Audit](06-pha-backend-build-scope.md)). |

## 3. Manager · Reminders / habits

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Habit list (supplements, hydration, walk, wind-down), times, categories, done/due | Optional clinical mirror: `CarePlan` (category self-care) + `Task` / `Goal` | 🟣 | **Habit engine in PHA DB**: definition, schedule (RRULE), completion log, streaks, adherence %, adaptive scaling on high-stress days. High churn, device-local, not clinical record. |
| Medication/supplement reminders | Source of truth is `MedicationRequest.dosageInstruction.timing` / `MedicationStatement.dosage` | 🟡 | Reminder generator reads active meds from FHIR and creates habit instances; adherence events live in PHA DB (optionally `MedicationAdministration` for clinically relevant adherence). |
| "Add proactive reminder" (free text e.g. *Evening Magnesium 200mg (18:30)*) | If it is a supplement the patient takes: `MedicationStatement` (patient-reported) | 🟡 | NLU to parse text → title/time/category; confirm with user; create habit (+ MedicationStatement if a supplement). |
| Push/local notifications | `Subscription` not usable (store-only) | 🔴 | Notification service (FCM/APNs), scheduler, quiet hours, timezone handling. |
| Streaks & weekly adherence | – | 🟣 | computed. |

## 4. Manager · Weight & Diet

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Weight, body-fat %, BMI, height | `Observation` category `vital-signs`: body weight `29463-7`, height `8302-2`, BMI `39156-5`, body fat `41982-0` (UCUM `kg`, `cm`, `kg/m2`, `%`); `GET /observations?patient=&code=29463-7&_sort=-date` | ✅ | Smart-scale ingestion → Observation (one per weigh-in, `device` ref). Weekly/monthly deltas computed. |
| Target weight (68 kg) & progress | `Goal` (`target.measure` = weight code, `detailQuantity` 68 kg, `dueDate`), `GET /goals?patient=&lifecycle-status=active` | ✅ | Progress % computed; goal CRUD from UI. |
| Daily calorie budget, macro targets | optional `NutritionOrder` only when a clinician/dietitian orders a diet | 🟣 | Nutrition-target calculator (BMR/TDEE, macros, condition-aware e.g. dyslipidaemia). |
| **Meal log** (name, time, kcal, protein) and hydration (ml) | R4 has **no food-intake resource** (`NutritionOrder` is an order, not a log) | 🔴/🟣 | Own meal & hydration tables. Optionally summarise daily totals as `Observation` with a local code if clinicians need them. |
| Food database / barcode / photo logging | – | 🔴 | Integrate a nutrition DB (USDA FDC, IFCT for India, Open Food Facts, branded-food API) and optional food-photo model. |
| Meal plan & grocery list | `NutritionOrder` (clinical diet) / otherwise none | 🟣 | Plan generator (LLM + rules + nutrient DB); grocery list tables; optional grocery-delivery integration. |
| Coaching text ("Nutrition & Metabolic Dietitian") | – | 🟣 | Agent. |

## 5. Manager · Sleep

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Last-night summary (duration, stages, bed/wake time, score) | One `Observation` per metric per night: total sleep, deep, REM, light, awake, latency, efficiency (LOINC sleep-duration family, e.g. `93832-4` sleep duration, `93831-6` deep, `93829-0` REM, `93830-8` light *(verify)*), `device` = ring/band, `effectivePeriod` = sleep window | 🟡 | **Do not push raw minute-level hypnograms into FHIR**: store raw in the wearable/time-series store, write **nightly summary Observations** (and a `component` set if desired). |
| 7-day stacked chart | `GET /observations?patient=&code=…&date=ge…&_sort=date` | ✅ | Aggregation/read-model in PHA backend (one call per chart). |
| Regularity %, sleep debt, latency, avg bed/wake, caffeine cut-off advice | – | 🟣 | Sleep analytics + coach agent. |
| Wind-down checklist | – | 🟣 | Habit engine. |
| "Open Sleep Analysis" A2UI action | – | 🟣 | A2UI payload from the agent. |

## 6. Manager · Family care

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Child profile (Mia, 3y) | Child = **its own `Patient`**; guardian link = `RelatedPerson` (`patient` = child, `relationship` = parent/guardian, `telecom`) | ✅ (data) / 🔴 (access) | The FHIR "user ↔ patient" link is **1:1 per org** (422 otherwise). **Proxy/delegated access must be built**: guardianship table in PHA DB (+ IAM delegation) so one account can act for several Patients; mirror in `RelatedPerson`; handle age-of-majority transition. |
| Growth percentiles | `Observation` height/weight/head-circumference (LOINC `8302-2`, `29463-7`, `9843-4`), `GET /observations?patient={child}&code=…` | 🟡 | **Growth-chart engine** (WHO/CDC/IAP LMS tables) to compute percentiles/z-scores; store computed percentile as `Observation` (optional). |
| Immunization history | `Immunization` (`vaccine-code` CVX, `occurrenceDateTime`, `lot-number`) | ✅ | CVX not loaded in the terminology service → validate/load CVX. |
| Immunization **calendar** (completed / due / scheduled, CDC/NHS/IAP) | `ImmunizationRecommendation` + `ImmunizationEvaluation` (stored, **not computed**) | 🔴 | **Immunization forecaster** (CDSi for US, UIP/IAP for India, NHS schedule) in PHA backend; writes `ImmunizationRecommendation` (`recommendation.forecastStatus` due/overdue/…, `dateCriterion`). Reminders from it. |
| Developmental milestones | `QuestionnaireResponse` (e.g. ASQ-style `Questionnaire`), or `Observation` | 🟣/🟡 | Milestone catalogue by age; parent checklist. |
| **Fever Triage**: weight-based paracetamol 15 mg/kg, ibuprofen 10 mg/kg (≥6 mo), red flags, ≥39 °C alert | Inputs from `Observation` weight `29463-7`, temperature `8310-5`; optional result as `RiskAssessment`/`Flag` | 🔴 | **Deterministic, clinician-reviewed rules engine** (never LLM-generated doses): dose tables with max daily dose, age/weight guards, red-flag logic, emergency escalation. Needs medical sign-off & versioning. |
| Child nutrition targets (kcal/protein/iron/calcium/fluids by age) | – | 🟣 | RDA tables (ICMR/WHO/AAP) + checklist tracking. |
| Rash visual check | → Video AI + `Media` | see §7 | |

## 7. Video AI

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Live camera session with AI (symptom/meds/lab) | – | 🔴 | **Realtime media pipeline**: WebRTC/LiveKit (or frame-upload streaming), session service, multimodal model gateway, latency/cost controls, consent screen, recording policy. |
| Snapshot of skin/throat | `Media` (`type` photo, `subject`, `bodySite`, `content.url`) + optional `Observation`/`ClinicalImpression` | 🟡 | **Binary storage is missing in FHIR** → store image in PHA object store (encrypted, signed URLs); `Media.content.url` points at it. |
| Medication label recognition ("Atorvastatin 10 mg + Vit D3 detected") | result to chat; optionally `MedicationStatement` after confirmation | 🟡 | Vision model + OCR → RxNorm mapping (terminology `search` + `$lookup`) → compare with active meds → confirm. |
| Lab report scan | same as §9 ingestion | 🟡 | |
| "Save to Chat" | – | 🟣 | store assistant message with attachment ref. |
| Safety badge ("Safety OK") | – | 🟣 | guardrail output. |
| Emergency while in call | – | 🟣 | escalate (region number). |

## 8. Devices / wearables

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Device inventory (ring, band, scale, BP cuff, CGM, watch, oximeter, sleep mat) | `Device` (`patient`, `type`, `manufacturer`, `model`, `status`, `udi`), `DeviceUseStatement` (patient uses device, `timingPeriod`), `DeviceMetric` (what a device measures, calibration, operational status) | ✅ | Create `Device` on pairing; PHA DB keeps volatile fields (connection state, battery, last-sync, sync interval, firmware, OAuth tokens). Device-detail "status/battery/firmware" → 🟣. |
| Pair / disconnect / Sync All | – | 🔴 | **Wearable integration hub**: Apple HealthKit & Android Health Connect (on-device SDK → upload), cloud APIs (Garmin, Fitbit, Oura, Withings, Dexcom, Whoop…), BLE for cuffs/oximeters, webhooks, token refresh, backfill, de-dup. The README names "Open Wearables" – evaluate it as this hub instead of building from scratch. |
| Latest readings per device (HR 64, SpO₂ 98, steps 7,840, BP 118/76, glucose 96, weight 71.4 …) | `Observation`: HR `8867-4`, SpO₂ `59408-5`, steps `55423-8`, BP panel `85354-9` (components `8480-6`/`8462-4`), glucose `2339-0`/`15074-8`, weight `29463-7`; `category=vital-signs|activity`; `device` reference | 🟡 | Normalise units; one Observation per **spot reading** (BP, weight, glucose spot, SpO₂ spot). |
| 24-h HR/SpO₂/HRV streams & charts | – | 🔴/🟡 | **High-frequency series must not go into FHIR one-row-per-sample** (each Observation = JSONB + several index rows; 1-min HR ≈ 1,440 resources/day/user). Keep raw in a time-series store (Timescale/ClickHouse/Open Wearables DB); write to FHIR: daily/hourly aggregates (resting HR, avg/min SpO₂, nightly HRV), abnormal-event Observations, and CGM summaries (time-in-range, GMI). |
| "Within your 28-day rolling baseline" banner | – | 🟣 | Baseline/anomaly service (rolling stats, personal z-scores). |
| Abnormal-value alerts (e.g. low SpO₂, high HR, hypo/hyperglycaemia) | `Flag`/`Task`/`Communication` as outputs | 🔴 | Rules/anomaly engine + notifications; escalate per safety policy. |

## 9. Care · Records vault (core)

This is the feature that maps best onto the FHIR server. The prototype's own category→resource defaults (`defaultResourceType`) are a start but the real mapping should be richer:

| Upload category (UI) | Always create | Structured resources to create (after human review) |
|---|---|---|
| **Lab Reports** | `DocumentReference` (the original file) | `DiagnosticReport` (category LAB, `result` → Observations, `presentedForm`/link to the DocumentReference) + one `Observation` per analyte (category `laboratory`, LOINC code, `valueQuantity` UCUM, `referenceRange`, `interpretation`, `effectiveDateTime`, `performer` lab Organization) |
| **Prescriptions** | `DocumentReference` | `MedicationRequest` (clinician-prescribed; `requester`, `dosageInstruction`, RxNorm `medicationCodeableConcept`) **or** `MedicationStatement` (patient-reported / OTC / supplements). The prototype uses only `MedicationStatement` – decide per source. |
| **Discharge Summaries** | `DocumentReference` | `Encounter` (class IMP, period, facility), `Condition` per diagnosis (ICD-10/SNOMED), `Procedure`, `MedicationRequest`/`Statement` for discharge meds, `Observation` for vitals (the prototype wrongly stores *resting BP* as a Condition), optional `Composition` (type discharge summary) |
| **Imaging** | `DocumentReference` (report PDF) / `Media` (images) | `ImagingStudy`, `DiagnosticReport` (category RAD, `conclusion`, `imagingStudy`) |
| **Vaccines** | `DocumentReference` | `Immunization` (CVX, `occurrenceDateTime`, `lotNumber`, `performer`, `status completed`) |
| **Allergies / history** (not in UI but should come out of extraction) | – | `AllergyIntolerance`, `FamilyMemberHistory`, `Condition` |

Plus for every AI-extracted write: a `Provenance` (target = created resources, `agent` = PHA ingestion service (Device/Organization), `entity` = source DocumentReference, `activity` = extract, `recorded`) – because **`meta` and `_tag`/`_source` can't be used** to label provenance on this server.

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| File upload (PDF/JPG/PNG/JSON) | `DocumentReference.content.attachment.url` | 🔴 (storage) | **Object store** (S3/Azure/MinIO), virus scan, size limits, encryption, signed URLs; PHA endpoint `POST /records/uploads`. |
| OCR + AI extraction → structured draft with LOINC/RxNorm codes, units, flags, reference ranges, confidence | Terminology: `GET /api/v1/terminology/search`, `POST /lookup`, `CodeSystem/$validate-code`, `ConceptMap/$translate` | 🔴 | **Ingestion pipeline**: OCR (cloud OCR or VLM) → LLM structuring → code mapping against the server's terminology → unit normalisation → plausibility checks → confidence scores → draft stored in PHA DB (statuses `uploading → extracting → pendingReview → savedToFhir`, as in the UI). |
| Review sheet edits (title, type, date, facility, per-item name/value/unit/flag) | – | 🟣 | Draft API: `GET/PATCH /records/drafts/{id}`. Keep drafts **out of FHIR** until confirmed (so FHIR only has `final` data). |
| **Confirm & Save** (`POST /v1/fhir/confirm-write`) | many `POST`s | 🟡 | **No transaction Bundle** → write in dependency order with an idempotency key (store created ids in the draft; search `identifier=` to detect retries) and **compensating deletes** on failure. The prototype's payload (`Bundle` + `recordId`, `documentReference`, `entries[]`, `valueString`) is not valid FHIR for this server (non-FHIR keys → 422, numeric values must be `valueQuantity`) – the PHA backend translates it. Example in [07](07-data-contracts-and-examples.md). |
| Vault list + filters (All/Labs/Rx/Discharge/Imaging/Vaccines) | `GET /document-references?patient=&category=…&_sort=-date`, or per resource | ✅ | Define category coding on `DocumentReference.category/type` (LOINC document types) so filters are a token search. Provide a **vault read-model endpoint** merging DocumentReference + children (use `_revinclude`). |
| Search box (title, facility, badge, biomarker) | `description`, `type`, `custodian`/`facility`, Observation `code` | 🟡 | `_text`/`_content` unsupported → build a search index (Postgres FTS / OpenSearch) fed by the ingestion pipeline and `_lastUpdated` polling; also supports semantic (vector) search for the agent. |
| Record detail (items, code+system, value, flag, reference range, source) | `GET /diagnostic-reports/{id}?` + `/observations?_id=` or `_include=DiagnosticReport:result` | ✅ | Format for region (convert mg/dL↔mmol/L at presentation: ×0.02586 chol, ×0.01129 TG, ×0.0555 glucose; keep the stored canonical unit). |
| Flags Normal/High/Low | `Observation.interpretation` (HL7 `ObservationInterpretation` N/H/L/HH/LL/A) + `referenceRange` | ✅ | Compute flag from the range/age/sex, not just from OCR text. |
| "Records: Synced" / regional sync (ABHA, MyChart/Apple Health Records, NHS, EU Patient Summary) | write the imported resources; `Consent`; `Provenance`; `Patient.identifier` | 🔴 | **External-EMR import adapters** – the "get from other EMRs and store in this EMR" flow: fetch FHIR R4 (or CDA/PDF) from the source, map & **rewrite references** (no transaction Bundle), de-duplicate, tag with Provenance, store consent, schedule periodic refresh. Per-scheme work and certification – see [06 §Integrations](06-pha-backend-build-scope.md). |
| Share records outward (hospital pre-registration "Bundle document", doctor pre-visit summary) | `Composition` + referenced resources, `Consent`, `AuditEvent` | 🔴 | **No `$document`/`$everything`** → backend assembles a `Bundle(type=document)` (or PDF) from searches, applies consent filters, records the disclosure. |
| Ask AI about this report | – | 🟣 | `POST /chat` with `context = DiagnosticReport/{id}`; agent fetches report + trend. |
| Delete/edit a record | `PATCH`/`DELETE` | 🟡 | No history/versioning → keep your own change log (`Provenance` + PHA audit table) before overwriting; soft-delete pattern (`status = entered-in-error`) rather than hard delete for clinical data. |

## 10. Care · Doctors & consults

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Specialist directory + 16 specialty chips | `GET /practitioner-roles?specialty=…&_include=PractitionerRole:practitioner&_include=PractitionerRole:organization&active=true`; `HealthcareService?specialty=` | ✅ (if doctors live in the tenant org) | Map the 16 UI specialties to a coded value set (SNOMED/NUCC/ABDM) – needs a specialty value set (`/org-concepts` can hold it). |
| Rating (★ 4.9), avg reply time, "Live Review" badge, "verified" | – | 🔴/🟣 | **Marketplace service**: ratings/reviews, SLA metrics, verification status (licence check – e.g. NMC/GMC/State board), availability-now flag, pricing. Join to FHIR by `Practitioner` id. |
| Availability / time slots (Now ~4 min, Today 14:30…) | `Schedule` (actor = PractitionerRole) → `GET /slots?schedule.actor=…&status=free&start=ge…` | ✅ (scheduled) / 🔴 (on-demand) | "Now" consults are a **queue/dispatch** problem (matching, SLA, timeouts) – not slots. Build dispatcher; create `Appointment` + `Encounter` when matched. |
| Book consult (video / in-person) | `POST /appointments` (`status=booked`, `participant` patient + practitioner, `slot`, `serviceType`, `appointmentType`, `supportingInformation` → pre-visit summary), then `PATCH /slots/{id}` `status=busy` | 🟡 | **No atomic booking / `$book` / If-Match** → race → double booking. Booking service with a distributed lock (Redis) around "check slot free → create appointment → mark slot busy", compensation on failure. Video link: store as `Appointment` extension/`comment` or an `Endpoint` (connection type) for the call. |
| Reschedule / cancel | `PATCH /appointments/{id}` (`status=cancelled`, `cancelationReason`), free the slot | 🟡 | same lock; notify both sides. |
| Pre-visit health summary (SBAR) with latest AI consult + wearable vitals | `Composition` (type: pre-visit summary) or `DocumentReference` | 🔴 | **Summary generator**: aggregator + LLM + deterministic fact table; patient previews & toggles inclusion (UI has the switch); stored as a Composition/PDF; shared to doctor via consent. |
| Doctor receives/answers (async "Live Human Doctor Review") | `Task` (owner = Practitioner, `focus`, status requested→completed), response as `Communication`/`ClinicalImpression`/`DiagnosticReport` | 🟡 | **Clinician-side surface** (doctor app/portal or EMR integration) – not in the prototype but required for the feature to function; secure messaging; SLA timers/escalation. |
| Tele-video consult | `Encounter` class `VR`, `Appointment` | 🔴 | Video service (WebRTC/LiveKit/Twilio/Agora/Daily), waiting room, recording policy, e-prescribing back to FHIR (`MedicationRequest`), consult notes (`Composition`/`ClinicalImpression`). |
| Payments for consults | `Invoice`/`ChargeItem`/`Account`/`PaymentNotice` (store) | 🔴 | Payment gateway, invoicing, refunds, tax, insurance co-pay – not shown in the prototype but unavoidable. |

## 11. Care · Hospitals

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Nearby connected hospitals (name, tier, distance) | `GET /locations?near=lat|lon|10|km&organization.type=prov` + `_include=Location:organization`; tier → `Organization.type`; "records connected" → exists an `Endpoint` (`connectionType` hl7-fhir-rest, `payloadType`) | ✅ | Requires hospitals to be onboarded as Organization/Location/Endpoint. Device location → `near`. Distance shown = compute or use the `near` result ordering. |
| Hospital registration / pre-registration | `Task` (registration request), `Patient.identifier` (hospital MRN), `Appointment`/`EpisodeOfCare`, `Consent` (share summary), `DocumentReference`/`Bundle` of shared summary | 🟡 | If the hospital runs its own EMR: **outbound integration** (FHIR/HL7/ABDM) to create the patient there and return the MRN; if on this FHIR server: cross-org copy under consent. Department → `HealthcareService`. |
| "Digital Health Record Bundle Preview" (Patient, Condition, MedicationStatement, Observation) | assembled from reads | 🔴 | Document-bundle builder (see §9 sharing). |

## 12. Care · Pharmacy

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Refill list (active meds, dosage, days left) | `GET /medication-requests?patient=&status=active` (+ `dispenseRequest`), `/medication-dispenses?patient=` for last fill & `daysSupply`; OTC supplements from `MedicationStatement` | ✅ data / 🟣 calc | Compute "days left" (last dispense + supply − today, or pill-count). |
| "Prescription Verified" | `MedicationRequest.requester`, `status=active`, authorised practitioner | ✅ | Display rule. |
| Generic / bioequivalent suggestion | `MedicationKnowledge` can hold a catalogue; RxNorm *relationships* not loaded | 🔴 | Drug database with brand↔generic mapping (RxNorm RXNREL import, or national drug DB). |
| Interaction / food-interaction safety check | result → `DetectedIssue` | 🔴 | DDI engine (see §2). |
| Order refill, 30-min delivery vs pickup | `MedicationRequest` (refill, `basedOn`/`priorPrescription`), `SupplyRequest`, `Task`, `MedicationDispense`, `SupplyDelivery` store the state | 🔴 | **Pharmacy network integration** (inventory, price, substitution, prescription transfer/validation, e-Rx rules per country, delivery logistics, payment, status webhooks) → state mirrored into the FHIR resources above. |
| Remaining-days alerts | – | 🟣 | Scheduler + notifications. |

## 13. Care · Insurance

| Feature | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Show active policy | `GET /coverages?patient=&status=active` (`type`, `payor`, `period`, `class`, `subscriber`) + `InsurancePlan` (plan catalogue) | ✅ | Region scheme labels (PPO/HSA-FSA, ABHA/TPA, NHS/Private, EHIC) are app config; add policy capture UI/OCR of insurance card. |
| Quick Coverage Check ("covered, 10 % co-pay") | `CoverageEligibilityRequest/Response` store the exchange; `InsurancePlan.plan.specificCost` for benefits; `ChargeItemDefinition` for prices | 🔴 | **Payer/TPA integration** (US X12 270/271 or Da Vinci APIs; India NHCX/TPA APIs; NHS/EHIC rules) + out-of-pocket estimator (benefits, deductible state, network, price list). The prototype's answer is hard-coded. |
| Claims / pre-auth / reimbursement tracking (not in UI but implied by "direct claim verification") | `Claim`, `ClaimResponse`, `ExplanationOfBenefit` | 🔴 | Claim submission + status polling adapters; EOB ingestion. |

## 14. Cross-cutting

| Concern | FHIR usage | Status | PHA backend work |
|---|---|---|---|
| Region config (units, emergency numbers, schemes, sync source, schedules) | – | 🟣 | Config service per region; terminology/unit rules; legal text. |
| Notifications (reminders, abnormal results, appointment, refill) | – | 🔴 | Push/email/SMS service + preferences. Triggers from FHIR need polling by `_lastUpdated` because the server emits no events. |
| Reacting to data written by *other* systems (hospital EMR pushes a new lab) | `GET /{type}?_lastUpdated=gt…` polling | 🟡 | Poller/outbox; ask FHIR team for webhooks/CDC ([05](05-fhir-server-gaps.md)). |
| Consent & sharing | `Consent`, `Provenance`, `AuditEvent` | ✅ store / 🔴 enforce | Consent engine in PHA backend (the FHIR server stores but does not enforce `Consent`). |
| Audit / compliance (HIPAA, DPDP India, GDPR, NHS DSPT) | `AuditEvent` (append-only) | ✅ | Emit AuditEvents for every PHI read/write by the backend and agents; retention; breach workflow. |
| Data export / portability | per-type searches | 🟡 | "Download my data" job (FHIR bundle zip) – no `$export`. |
| Terminology / validation | `/api/v1/terminology`, `/api/v1/validate/` | ✅ | Use in ingestion and for QA. |
| Localisation / language | `Patient.communication` | 🟣 | i18n of content; LLM language. |

## 15. Summary matrix

| Area | Mostly FHIR | FHIR + workaround | PHA-only | Missing (must build / integrate) |
|---|---|---|---|---|
| Onboarding/profile | Patient create/link/identifiers | – | prefs, region, guest | ABHA/NHS/EU/MyChart linking |
| Ask PHA | context reads, audit | save-to-record, human handoff | chat, memory, score, guardrails | DDI engine, agent platform |
| Manager – habits | meds source | med reminders | habits, streaks | notifications |
| Manager – diet | weight, goal | – | meal log, plans | food DB |
| Manager – sleep | nightly Observations | summaries not raw | analytics | – |
| Manager – family | Patient/RelatedPerson, Immunization | growth percentiles | milestones, RDA | proxy access, fever-dose engine, immunization forecaster |
| Video AI | Media metadata | image storage | session logs | realtime A/V + vision pipeline |
| Devices | Device, DeviceMetric, DeviceUseStatement, spot Observations | aggregates only | connection state | wearable hub, time-series store, alerts |
| Records vault | **everything clinical** | atomic writes, search, provenance | drafts | object storage, OCR/LLM extraction, EMR import adapters |
| Doctors | PractitionerRole, Schedule, Slot, Appointment | booking lock | ratings (marketplace) | on-demand dispatch, video, clinician side, payments |
| Hospitals | Organization, Location (`near`), Endpoint | registration | – | outbound EMR integration, document bundle |
| Pharmacy | MedicationRequest/Dispense, SupplyRequest | refill calc | – | pharmacy network, DDI, generics DB |
| Insurance | Coverage, InsurancePlan | – | scheme labels | payer/TPA eligibility & claims |
