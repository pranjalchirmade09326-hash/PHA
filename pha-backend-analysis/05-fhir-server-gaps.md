# 05 · Gaps in the FHIR Server (and what to do about each)

> Part of the [PHA Backend Analysis](README.md). These are capabilities the PHA needs that the FHIR server does **not** provide today. For each: the evidence, the impact on PHA, a **workaround the PHA backend can ship now**, and a **recommendation for the FHIR team**.
> Priority: **P0** blocks a core flow or is a safety/compliance risk · **P1** strongly recommended before launch · **P2** nice to have.

## Summary

| # | Gap | Priority | Needed by | Ship-now workaround | Ask FHIR team |
|---|---|---|---|---|---|
| G1 | No transaction/batch Bundle | **P0** | Records save, EMR import, booking | Saga + idempotency + compensating deletes | `POST {FHIR}` transaction (atomic) |
| G2 | No binary/file storage | **P0** | Uploads, scans, Media, images | Object store; store `url` in DocumentReference/Media | `Binary` + signed-URL/storage service (or formally declare out of scope) |
| G3 | No event delivery (Subscription is store-only) | **P0** | Alerts, reminders from hospital-written data, agent triggers | Poll `_lastUpdated` | Webhook/rest-hook delivery or outbox/CDC |
| G4 | No versioning/history/ETag/conditional ops | P1 | Audit of edits, safe concurrent updates, de-dup | Own change log; `identifier` search before create; lock | `meta.versionId`, `_history`, `If-Match`, conditional create (`If-None-Exist`) |
| G5 | No `Patient/$everything`, `$document`, `$export` | P1 | Patient summary, share-with-doctor, data download | Aggregator service | `Patient/$everything` (+ `_type`, `_since`) |
| G6 | Strict tenancy – no cross-org read | **P0 (design)** | Doctor/hospital sharing, directory | PHA-mediated copies; single PHA org | Decide model (see [01 §5](01-architecture-and-scope.md)); optionally a "shared directory" scope |
| G7 | 1 user ↔ 1 Patient per org | P1 | Family/proxy access | PHA guardianship table + IAM delegation | Allow `RelatedPerson`-based proxy resolution in `/me`-style routes |
| G8 | Quantity search has no UCUM conversion | P1 | Cross-unit trends/filters (mg/dL vs mmol/L) | Canonical unit per analyte at write time | UCUM-aware quantity matching |
| G9 | Unsupported search params: `_text`, `_content`, `_has`, `_tag`, `_source`, `_security`, `_profile`, `_list`, `_type`, `_filter` | P1 | Vault search, provenance labels, "AI-extracted" tagging | PHA search index; use `Provenance` | At least `_tag`/`_source`/`_has` |
| G10 | `meta` is server-managed – client `meta.source/tag/security` ignored | P1 | Marking AI-extracted/imported/confidential data | `Provenance` + extensions | Honour `meta.source`/`security`/`tag` on write |
| G11 | Terminology: CVX not loaded, RxNorm relationships not loaded, no national/specialty value sets | P1 | Vaccines, generics, specialty filter, ABDM/NHS codes | Load CVX/v3 tables; own concept maps in `/org-concepts` | Loader for CVX, RxNorm REL, UCUM, specialty/value sets |
| G12 | No business logic: eligibility, claims, interaction, forecasting, scheduling | P1 | Insurance, pharmacy, immunization, booking | Build in PHA backend / integrate | Keep out of scope (correct layering) |
| G13 | No atomic slot booking / `$book` | P1 | Doctor booking | Distributed lock + compensation | `Appointment/$book` or optimistic concurrency |
| G14 | `Consent` stored but not enforced | **P0 (compliance)** | Sharing, import/export, agent access | PHA consent engine | Optionally consent-aware reads |
| G15 | Delete is hard; no cascade/compartment delete | P1 | Right to erasure, account closure | Erase job enumerating `patient=` | `Patient/$purge` / compartment delete with audit |
| G16 | High-volume time-series not suited to Observation-per-sample | P1 | Wearable streams | Time-series DB + FHIR aggregates | `SampledData`-friendly storage/search or a vitals fast-path |
| G17 | No browser/mobile-facing access (CORS off) / no SMART on FHIR | P2 (by design) | Direct patient apps, 3rd-party apps | BFF only | Keep as is; IAM owns SMART |
| G18 | Stale/out-of-sync docs & no published OpenAPI client | P2 | Developer onboarding | Generate client from `/openapi.json` | Refresh `fhir-server-comprehensive-analysis.md` |

---

## G1 · No transaction / batch Bundle  — **P0**

- **Evidence:** CapabilityStatement example lists only `read, create, patch, delete, search-type`; routes mounted are the per-resource routers plus `/metadata`; no handler accepts a `Bundle` at the base. `conditionalCreate: false`.
- **Impact:** saving a lab report = ~1 DocumentReference + 1 DiagnosticReport + N Observations + 1 Provenance (≈10 calls). A failure mid-way leaves half a record. EMR import (hundreds of resources with `urn:uuid:` references) cannot be sent as one bundle, and cross-references must be rewritten to server ids.
- **Workaround (PHA backend):**
  1. Draft is the unit of work; assign an **idempotency key** and a stable business `identifier` (system `https://pha.example/draft`, value = draft id) to every resource.
  2. Create in dependency order (Patient → Encounter/Organization → Observations → DiagnosticReport → DocumentReference → Provenance); persist returned ids in the draft after each step.
  3. On retry: `GET /{type}?identifier=…` to skip what already exists.
  4. On unrecoverable failure: compensating `DELETE`s in reverse order, mark draft `failed`.
  5. Rewrite `urn:uuid` → `Type/id` while importing external bundles (topological sort).
- **Ask:** `POST {FHIR}` with `Bundle.type = transaction | batch`, with intra-bundle reference resolution and a single DB transaction (the service layer is already "one DB transaction per resource", so this is a coordinator).

## G2 · No binary / file storage  — **P0**

- **Evidence:** no `Binary` route; no upload/multipart handling; `DocumentReference` indexes `attachment.url/contentType` only; JSONB body.
- **Impact:** lab PDFs, scans, photos, Video-AI snapshots, doctor reports have nowhere to live. Inline base64 in JSONB would bloat rows/indexes and hit request-size limits.
- **Workaround:** PHA **document store** (S3-compatible, KMS-encrypted, per-patient prefix, malware scan, content-hash de-dup, short-lived signed URLs). Put an **authenticated PHA URL** (not a public one) into `attachment.url`, with `hash` (sha1 base64) and `size`. A tiny proxy endpoint enforces patient ownership.
- **Ask:** either add `Binary` + storage backend, or document officially that attachments are external.

## G3 · No event delivery  — **P0**

- **Evidence:** `Subscription` and `MessageHeader` routers say "nothing is notified" / "`$process-message` is not built".
- **Impact:** PHA cannot react when *another system* writes data (a hospital posts a lab result; a doctor completes a Task). Reminders, alerts, "Records: Synced", agent triggers all depend on this.
- **Workaround:** poller per resource type using `GET {FHIR}/{type}?_lastUpdated=gt{cursor}&_sort=_lastUpdated&_count=200` (verify `_lastUpdated` sorting on the types used), per-tenant cursor, de-dup by `id+lastUpdated`. Writes made *by the PHA backend itself* publish their own events (no polling needed).
- **Ask:** rest-hook delivery for `Subscription` (criteria = search URL) or a Postgres outbox/CDC stream (Debezium → Kafka/Redis Streams). The in-repo AI-orchestration doc already assumes an "Event Bus" in front of the workflow engine.

## G4 · No versioning / history / ETag / conditional operations — P1

- **Evidence:** `versioning: no-version`; no `PUT`; PATCH is merge-patch with list replacement; no `_history`.
- **Impact:** (a) a mistaken or AI-caused edit cannot be rolled back; (b) concurrent updates are last-writer-wins; (c) no "create if not exists" → duplicates on retry; (d) clinical-safety expectation of an edit trail.
- **Workaround:** PHA change-log table (before/after JSON per write) + `Provenance`; prefer **additive** writes (new Observation, mark the old `entered-in-error`) over overwriting; `identifier`-based de-dup; advisory locks around read-modify-write.
- **Ask:** `meta.versionId`, `ETag`/`If-Match`, `_history`, `If-None-Exist`.

## G5 · No `$everything` / `$document` / `$export` — P1

- **Workaround:** patient-summary aggregator (parallel `?patient=` searches; `Patient?_id=…&_revinclude=Observation:patient&_revinclude=Condition:patient…` helps but is paged to 200 per call). Document bundle builder for sharing. Export job for "download my data".
- **Ask:** `Patient/$everything` (with `_since`, `_type`, `_count`) and bulk `$export` for analytics.

## G6 · Strict multi-tenancy — **P0 (design decision)**

- **Evidence:** `CLAUDE.md` "Multi-Tenancy & Ownership": tenant from token `activeOrganizationId`; no org-less or super-admin bypass; other-org reads → 404; relative references to other-org resources → 422.
- **Impact:** see [01 §5](01-architecture-and-scope.md): vault location, doctor directory, doctor access to patient data, hospital integration.
- **Options:**
  | Option | Description | Pros | Cons |
  |---|---|---|---|
  | A. Single PHA org (recommended start) | All consumer data + onboarded doctors/hospitals' *directory* data in one org; clinical sharing via PHA-mediated snapshots | Simple, matches current server, strong isolation | Doctors/hospitals don't see live data; copies must be refreshed |
  | B. Org per hospital + PHA org | Hospital EMR stays in its org; PHA backend imports/exports under consent | Real hospital integration | Heavy sync/de-dup; identity matching |
  | C. Add cross-org "shared read" grant in the server | Server-side feature | Cleanest UX | Largest change; touches the security model |

## G7 · One user ↔ one Patient per org — P1

- **Evidence:** `PUT /patients/{id}/user` returns 422 if the user is already linked to another patient in the org.
- **Impact:** the Family Care tab (child "Mia") needs a guardian to act on another Patient.
- **Workaround:** PHA guardianship model (`guardian_user_id`, `patient_id`, `relationship`, `scope`, `valid_until`) + IAM delegation tokens/claims (IAM team) + `RelatedPerson` mirror. All PHA endpoints take an explicit `patient_id` and check delegation before calling FHIR with a service identity.

## G8 · No UCUM conversion in quantity search — P1

- **Evidence:** `app/fhir/search/quantity.py`: "Units are compared as written — no UCUM conversion".
- **Impact:** `value-quantity` filters and "LDL > 100 mg/dL" alerts silently miss values stored as mmol/L (UK/EU region).
- **Workaround:** **Store canonical units** (convention: mg/dL for lipids/glucose, kg, cm, °C, bpm, mmHg) with UCUM system `http://unitsofmeasure.org`, and keep the originally reported value/unit in an extension or in the DocumentReference; convert at presentation (the UI already does this with fixed factors). Document the canonical-unit table in [07](07-data-contracts-and-examples.md).

## G9 · Missing common search parameters — P1

- **Evidence:** `UNSUPPORTED_COMMON` in `app/fhir/search/parser.py`: `_tag, _profile, _security, _source, _text, _content, _list, _has, _type, _filter`.
- **Impact:** no free-text search, no "everything for this patient" via `_type`, no `_has:Observation:patient:code=…` to find patients by results, no tag-based filtering of drafts/AI data.
- **Workaround:** PHA search index; keep drafts outside FHIR; use `Provenance` (`_revinclude=Provenance:target` works on all resources) instead of tags.

## G10 · `meta` is server-managed — P1

- **Evidence:** "server-managed `id`/`meta` are ignored" on create.
- **Impact:** cannot label resources as `AI-extracted`, `patient-reported`, `imported-from-ABDM`, or apply `security` labels (e.g. restricted/sensitive such as mental-health, HIV).
- **Workaround:** `Provenance` per write; for sensitivity use `Consent` + PHA-side filtering; optionally FHIR extensions on the resource body.

## G11 · Terminology gaps — P1

- **Evidence:** `terminology_data/README.md` loads FHIR built-ins, v2/v3, ICD-10-CM, LOINC Core, RxNorm RXNCONSO, SNOMED US. Not present: CVX, RxNorm relationships (RXNREL), UCUM unit list, national drug/specialty/procedure systems (India ABDM/NHA value sets, NHS dm+d, EU).
- **Impact:** vaccine coding (app uses CVX 158/115), generic/brand lookups for Pharmacy, specialty filter, regional codes for ABHA/NHS/EU imports.
- **Workaround:** load CVX (CDC) and needed regional systems through the existing org-concept / import mechanism; maintain a `ConceptMap` of UI labels → codes; fall back to text-only `CodeableConcept` for unmapped items (flag for review).
- **Ask:** loaders for CVX, RxNorm REL, specialty value sets; confirm how strictly field bindings reject unknown codes.

## G12 · Business logic is deliberately not in the server — P1 (informational)

Correct layering, but it means these must exist **somewhere** (PHA backend or third party): eligibility/claims, drug-interaction checks, immunization forecasting, growth percentiles, dose calculators, scheduling/dispatch, notifications, document generation (see [06](06-pha-backend-build-scope.md)). The FHIR server already has the *storage shapes* for their outputs (`CoverageEligibilityResponse`, `DetectedIssue`, `ImmunizationRecommendation`, `Task`…).

## G13 · No atomic slot booking — P1

- **Workaround:** Redis lock on `slot:{id}`; sequence: re-read slot (`status=free`) → create `Appointment` → `PATCH Slot status=busy`; compensate on failure; reconcile job for orphaned busy slots/appointments.
- **Ask:** `Appointment/$book` or optimistic concurrency via G4.

## G14 · Consent stored, not enforced — **P0 (compliance)**

- **Impact:** every sharing flow (doctor review, hospital registration, EMR import/export, agent access to sensitive categories) needs a decision point.
- **Workaround:** PHA consent service evaluates `Consent` (and PHA-side purpose-of-use) before releasing data; log decision in `AuditEvent`.

## G15 · Hard delete only, no compartment purge — P1

- **Workaround:** erase job: for each resource type in the patient compartment, `GET /{type}?patient={id}&_elements=id&_count=200` (paged) → `DELETE`; keep a tombstone (what/when/who) in PHA audit; decide retention for `AuditEvent` (append-only, cannot be deleted through the API).

## G16 · Time-series volume — P1

- **Evidence:** every Observation = JSONB `content` + index/child rows (token/reference/quantity/date tables) per `docs/data-modeling-strategy`.
- **Workaround:** raw wearable streams in a TSDB; FHIR gets aggregates and events (see [04 §8](04-feature-to-fhir-mapping.md)). Rule of thumb: **anything a clinician would read goes to FHIR; anything a chart would plot minute-by-minute stays in the TSDB.**

## Things that are *not* gaps (to avoid wasted work)

- **Search** is excellent (all R4 parameters, chaining, `_include/_revinclude`, composites, `near`, paging) – no need for a parallel query layer for clinical reads.
- **Terminology** `$lookup/$validate-code/$subsumes/$expand/$translate/$closure` exist – use them for coding rather than bundling a second terminology DB.
- **Validation** endpoint (`/api/v1/validate/`) exists – use it in CI to test generated payloads.
- **Audit/Provenance** resources exist and `_revinclude=Provenance:target` works everywhere.
- **Wide R4 resource coverage** (94 resources) – we do not need custom resources for any clinical feature in the UI.
