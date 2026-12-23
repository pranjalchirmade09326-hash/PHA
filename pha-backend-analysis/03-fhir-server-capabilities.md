# 03 · FHIR Server Capabilities (verified from the code)

> Part of the [PHA Backend Analysis](README.md). Everything here was checked against `hms/fhir-server` source and its own docs (`CLAUDE.md`, `docs/resource-status.md`, `docs/search-architecture/pending-search-capabilities.md`, `docs/terminology-service/*`). Where something is inferred rather than read, it is marked *(verify)*.
> Note: `docs/fhir-server-comprehensive-analysis.md` in that repo is dated 2026-05-30 and is **stale** (it says 34 resources and unenforced RBAC). Use `resource-status.md` and `CLAUDE.md` instead.

## 1. Base URLs

| Purpose | URL |
|---|---|
| FHIR resources | `{FHIR}` = `/api/fhir/v1/…` |
| CapabilityStatement | `GET {FHIR}/metadata` (generated from the search registries) |
| OpenAPI | `/openapi.json` (also `/docs`, `/docs/scalar`) |
| Terminology service | `/api/v1/terminology/…` |
| Ad-hoc validator | `POST /api/v1/validate/` (any resource → `OperationOutcome`) |
| Health | `GET /health` (always on) |

Format: **`application/fhir+json` only** (R4, `fhirVersion 4.0.1`). XML → 406.

## 2. Uniform interaction set (every resource)

| Interaction | HTTP | Notes |
|---|---|---|
| create | `POST {FHIR}/{type}` | 201, body = full R4 resource. Server assigns `id` and `meta` (client values ignored). Non-FHIR keys → 422. |
| read | `GET {FHIR}/{type}/{id}` | `id` is a numeric public sequence id (see §6). |
| search | `GET {FHIR}/{type}?…` and `POST {FHIR}/{type}/_search` (form-encoded) | Returns a `searchset` Bundle. |
| patch | `PATCH {FHIR}/{type}/{id}` | **JSON merge-patch** on top-level elements; a supplied list *replaces* the whole list; `null` clears. |
| delete | `DELETE {FHIR}/{type}/{id}` | Hard delete, 204. (`AuditEvent` is append-only: create/read/search only.) |

Extras: `Patient` and `Practitioner` have `GET /me`, `GET|PUT|DELETE /{id}/user` (IAM link; **out of scope**, just needed to know they exist).

### Route names (plural kebab-case) – confirmed for the resources this project needs

`/patients` `/practitioners` `/practitioner-roles` `/organizations` `/locations` `/healthcare-services` `/endpoints` `/schedules` `/slots` `/appointments` `/appointment-responses` `/encounters` `/observations` `/diagnostic-reports` `/document-references` `/media` `/imaging-studies` `/conditions` `/allergy-intolerances` `/medication-requests` `/medication-statements` `/medications` `/immunizations` `/devices` `/device-metrics` `/device-use-statements` `/device-requests` `/coverages` `/insurance-plans` `/related-persons` `/goals` `/care-plans` `/care-teams` `/questionnaire-responses` `/nutrition-orders` `/service-requests` `/subscriptions` `/supply-requests` `/supply-deliveries` `/charge-items` `/invoices` `/claims` `/claim-responses` `/explanation-of-benefits` `/coverage-eligibility-requests` `/coverage-eligibility-responses`.
By the same pattern: `/tasks` `/communications` `/communication-requests` `/consents` `/provenances` `/audit-events` `/compositions` `/lists` `/flags` `/risk-assessments` `/detected-issues` `/family-member-histories` `/immunization-recommendations` `/immunization-evaluations` `/medication-dispenses` `/medication-administrations` `/medication-knowledge` *(confirm exact spelling in `/openapi.json`)*.

## 3. Search engine (the strongest part of the server)

Implemented for all 94 resources, every R4 search parameter of each resource (Observation: all 38; DocumentReference: 24; Patient: 23 …).

| Capability | Status |
|---|---|
| All R4 parameter types: token, string, date, reference, quantity, number, uri, composite | ✅ |
| Modifiers (`:exact`, `:contains`, `:missing`, `:not`, `:above/:below`, `:Type` …), prefixes (`gt`, `lt`, `ge`, `le`, `eq`, `ne`, `sa`, `eb`, `ap`) | ✅ |
| Chaining (`patient.name=`, `performer:Practitioner.name=`) | ✅ |
| `_include`, `_revinclude` (incl. `Patient?_revinclude=Observation:patient`, `_revinclude=Provenance:target` on every resource) | ✅ |
| `_sort` (multi-key, `-desc`), `_count` (default **50**, max **200**, `0` = count only), `_offset`, `_total`, `_summary`, `_elements` | ✅ |
| `_lastUpdated`, `_id` on every resource | ✅ (useful for polling, see [05](05-fhir-server-gaps.md)) |
| Observation composites: `code-value-quantity`, `component-code-value-quantity` (e.g. systolic BP > 140) | ✅ |
| Location `near` (geo distance) | ✅ |
| Searching Patient data by `patient=` / `subject=` on every clinical resource | ✅ |

**Not supported** (treated as unknown parameters – ignored and reported in lenient mode): `_tag`, `_profile`, `_security`, `_source`, `_text`, `_content`, `_list`, `_has`, `_type`, `_filter`.
Implications: no free-text search across a resource, no reverse chaining (`_has`), no tag-based labelling of AI-extracted data, no `_type`-spanning searches (`GET {FHIR}?_type=…`; there is no system-level search at all).

**Quantity search compares units as written – no UCUM conversion.** `value-quantity=gt100|http://unitsofmeasure.org|mg/dL` will not match a value stored as mmol/L. → The PHA backend must store **one canonical unit per analyte** (or keep the original in an extension/`Observation.valueQuantity` plus a canonical twin) and convert only for display.

## 4. Writes, validation and referential integrity

- Body is validated against **base FHIR R4** (plus optional country/org profiles via the `fhir-profiles` resource). Unknown keys are rejected (422); valid-but-unknown-to-the-server elements are stored as sent.
- **Relative references must exist in the caller's org** (e.g. `Observation.subject = Patient/10001` → 422 if missing). Absolute URLs, logical references and some types (`Device` subject, `Reference(Any)` targets noted per resource) are stored without checking. Create order therefore matters: Patient → (Practitioner/Organization/Encounter) → Observation → DiagnosticReport.
- Terminology field bindings are described in `docs/terminology-service/06-validation-and-field-bindings.md` *(verify how strict they are for the codings we will send – test early with `POST /api/v1/validate/`)*.
- Patient creation adds a default MRN identifier (type `MR`, value = public id) unless the client sends one.
- Multi-tenancy, 404-not-403 across orgs, `created_by`/`updated_by` from the JWT (never from the body).

## 5. Terminology service (`/api/v1/terminology`)

Loaded content (per `terminology_data/README.md`): FHIR R4 built-in code systems/value sets, v2/v3 tables, **ICD-10-CM**, **LOINC (Core)**, **RxNorm (RXNCONSO names only)**, **SNOMED CT (US edition + hierarchy)**.

| Need | Endpoint |
|---|---|
| Free-text concept search (trigram on display) | `GET /api/v1/terminology/search?q=ldl&system=…` |
| Lookup one / many | `POST /lookup`, `POST /lookup-batch` |
| FHIR operations | `GET/POST /CodeSystem/$lookup`, `$validate-code`, `$subsumes`; `/ValueSet/$expand`, `$validate-code`; `/ConceptMap/$translate`; `/$closure` |
| Validate a code against a field binding | `POST /validation…` |
| Org-specific concepts | `/org-concepts` (CRUD) |

Gaps: **CVX (vaccines) is not listed as loaded** (the app uses CVX 158/115), no RxNorm relationships (generic ↔ brand), no India/NHS/EU national code systems or specialty/occupation value sets. See [05](05-fhir-server-gaps.md).

## 6. Identifiers and sequence blocks

Public ids are integers from per-type blocks (Patient 10000+, Encounter 20000+, Practitioner 30000+, Appointment 40000+, ServiceRequest 80000+, MedicationRequest 90000+, DiagnosticReport 110000+, Condition 120000+, Observation 160000+, DocumentReference 320000+, Immunization 330000+, Device 630000+ …). References are written `Patient/10001`. The internal PK is never exposed.

## 7. What the server does NOT do (summary – details/impact in [05](05-fhir-server-gaps.md))

| # | Not available |
|---|---|
| 1 | **Transaction / batch Bundles** (`POST {FHIR}` with a Bundle) – multi-resource writes are not atomic |
| 2 | **Binary / file storage** – no upload endpoint, no object store; `DocumentReference.content.attachment` and `Media.content` only hold `url` or inline `data` in JSON |
| 3 | **Event delivery** – `Subscription` is stored but "nothing is notified"; no webhooks/queue; `MessageHeader` is stored, `$process-message` not built |
| 4 | **Versioning / history / PUT / ETag / conditional create-update** (`versioning: no-version`) |
| 5 | **Operations**: no `Patient/$everything`, `$document`, `$match`, `$export`, `$book` etc. (only terminology `$`-operations exist) |
| 6 | **Business logic**: eligibility, claims adjudication, scheduling optimisation, immunization forecasting, drug-interaction checking – resources exist to *store* results, nothing computes them |
| 7 | **Cross-org reads** (tenancy) |
| 8 | **System-level search**, `_text`, `_has`, `_tag` |
| 9 | **Unit conversion in search** |
| 10 | **Browser-facing access** (CORS off) and SMART-on-FHIR launch (IAM topic) |

## 8. Resource cheat-sheet – which resources matter for PHA

| Domain | Resources (all ✅ built) |
|---|---|
| Identity | `Patient`, `RelatedPerson`, `Person`, `Consent` |
| Providers / directory | `Practitioner`, `PractitionerRole`, `Organization`, `OrganizationAffiliation`, `Location`, `HealthcareService`, `Endpoint`, `CareTeam` |
| Scheduling | `Schedule`, `Slot`, `Appointment`, `AppointmentResponse`, `Encounter`, `EpisodeOfCare` |
| Clinical record | `Observation`, `DiagnosticReport`, `Condition`, `AllergyIntolerance`, `Procedure`, `Immunization`, `ImmunizationRecommendation`, `ImmunizationEvaluation`, `FamilyMemberHistory`, `RiskAssessment`, `ClinicalImpression`, `DetectedIssue`, `Flag` |
| Medications | `MedicationRequest`, `MedicationStatement`, `MedicationDispense`, `MedicationAdministration`, `Medication`, `MedicationKnowledge` |
| Documents / media | `DocumentReference`, `DocumentManifest`, `Composition`, `Media`, `ImagingStudy`, `List` |
| Care planning | `CarePlan`, `Goal`, `Task`, `ServiceRequest`, `NutritionOrder`, `Questionnaire`, `QuestionnaireResponse`, `PlanDefinition`, `ActivityDefinition` |
| Devices | `Device`, `DeviceMetric`, `DeviceUseStatement`, `DeviceRequest` |
| Coverage / money | `Coverage`, `InsurancePlan`, `CoverageEligibilityRequest/Response`, `Claim`, `ClaimResponse`, `ExplanationOfBenefit`, `Account`, `ChargeItem`, `Invoice`, `PaymentNotice` |
| Comms | `Communication`, `CommunicationRequest`, `Subscription` (store-only), `MessageHeader` (store-only) |
| Audit / trust | `Provenance`, `AuditEvent` (append-only) |
| Pharmacy logistics | `SupplyRequest`, `SupplyDelivery` |
