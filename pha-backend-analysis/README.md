# PHA Backend Analysis

**Personal Health Assistant (PHA) – what the mobile UI needs from a backend, what the existing FHIR R4 server already provides, what it lacks, and what must be built.**

| | |
|---|---|
| Date | 2026-12-21 |
| Inputs | Flutter prototype `PHA/app/lib` (UI only, no backend calls) · FHIR server `hms/fhir-server` (FastAPI + PostgreSQL, FHIR R4, 94 resources) |
| Out of scope | Authentication / authorization / IAM (already exists; only the Patient↔user link endpoints are relevant) |
| Audience | The team that will build the PHA backend (backend developers, architects, product) |

---

## 1. Executive summary

**The prototype** has five areas – *Ask PHA* (multi-agent chat), *Manager* (habits, weight & diet, sleep, family care), *Video AI*, *Devices* (wearables), *Care* (health-records vault, doctors, hospitals, pharmacy, insurance) – plus onboarding, region (US/IN/UK/EU) and Elder Mode. Everything is mocked.

**The FHIR server is a strong clinical data layer.** It covers every clinical resource the UI needs (Patient, Observation, DiagnosticReport, DocumentReference, MedicationRequest/Statement, Immunization, Condition, Goal, Device, Appointment/Slot/Schedule, Coverage, Consent, Provenance, AuditEvent …), with a complete R4 search engine (chaining, `_include/_revinclude`, composites, geo `near`, paging), terminology services (LOINC, SNOMED, ICD-10-CM, RxNorm) and a validator. The **Care → Records vault is almost entirely FHIR-backed.**

**But it is deliberately only a data layer.** It has no transactions across resources, no file storage, no event delivery, no versioning, no `$everything`, strict single-organization tenancy, and no business logic (eligibility, interaction checking, immunization forecasting, booking, notifications…).

**Therefore the PHA backend is a new service in front of it** (the app never calls FHIR directly). Rough split of the UI's backend needs:

| Share | What |
|---|---|
| ✅ **Use as-is from FHIR** | Patient identity, vitals/lab/clinical records, meds, immunizations, goals, devices metadata, directory (practitioners/locations/schedules/slots), appointments, coverage records, consent/audit/provenance storage, terminology & validation |
| 🟡 **FHIR + workaround** | Atomic multi-resource saves, booking without double-booking, sharing/summary bundles, search, change detection, erasure, unit-safe queries, family/proxy access |
| 🟣 **PHA-only (not FHIR)** | Chat/agents/memory, health score, habits & streaks, meal/hydration logs, notifications, region config, device connection state, ratings/reviews |
| 🔴 **Missing – build or integrate** | OCR/LLM record extraction, object storage, EMR/ABDM/NHS/EU/MyChart import, wearable hub + time-series store, video AI & telehealth, drug-interaction/dose/immunization/growth engines, pharmacy network, payer eligibility/claims, clinician-side app, payments |

**Top decisions to make now** ([details](08-roadmap-and-open-questions.md)): (1) tenancy model – one PHA org vs per-hospital orgs; (2) whether the FHIR team will add *transaction Bundle*, *Binary*, *webhooks/CDC*, *versioning* (long-lead) or we ship workarounds; (3) launch region(s); (4) regulatory positioning of dosing/triage/interaction features.

---

## 2. How to read these documents

| # | File | Read it to … | Best for |
|---|---|---|---|
| 01 | [Architecture & scope](01-architecture-and-scope.md) | Understand the target architecture, the legend (✅🟡🔴🟣), scope limits, and the **tenancy decision** | Everyone – start here |
| 02 | [UI feature inventory](02-ui-feature-inventory.md) | See every screen/feature in the prototype in one place | Backend devs new to the app, product |
| 03 | [FHIR server capabilities](03-fhir-server-capabilities.md) | Know exactly which endpoints, search features, terminology and limits the FHIR server has (verified from code) | Backend devs, integrators |
| 04 | [Feature → FHIR mapping](04-feature-to-fhir-mapping.md) | **The core report:** per screen/feature – which FHIR resources & calls to use, what's missing, what the PHA backend must add | Backend devs, architects |
| 05 | [FHIR server gaps](05-fhir-server-gaps.md) | Prioritised list of what the FHIR server lacks, impact, our workaround, and what to ask the FHIR team | FHIR team, tech leads |
| 06 | [PHA backend build scope](06-pha-backend-build-scope.md) | The services to build, the PHA database, and a proposed app-facing API per screen | Architects, backend leads |
| 07 | [Data contracts & examples](07-data-contracts-and-examples.md) | Copy-ready FHIR payloads, canonical units, fixes to the prototype's `confirm-write` payload | Backend devs |
| 08 | [Roadmap, risks & open questions](08-roadmap-and-open-questions.md) | Phasing, risk register, decisions needed | PM, leads |

### Suggested paths

- **"Give me the 10-minute version":** this README → [05 summary table](05-fhir-server-gaps.md#summary) → [04 §15 matrix](04-feature-to-fhir-mapping.md#15-summary-matrix).
- **Backend developer starting work:** 01 → 03 → 04 (your screen) → 07 → 06 (your service).
- **Architect / tech lead:** 01 → 05 → 06 → 08.
- **FHIR server team:** 03 → 05 (gaps and asks).
- **Product / PM:** 02 → this README → 08.

---

## 3. Key findings at a glance

1. **No Flutter code talks to a server today** – all screens use `PhaStaticData` / seed records / timers; the only backend contract hint is the `POST /v1/fhir/confirm-write` payload, which is **not valid for the FHIR server** (non-FHIR keys, `valueString`, no transaction support) and must be translated by the PHA backend ([07 §1](07-data-contracts-and-examples.md)).
2. **FHIR server base:** `/api/fhir/v1`; uniform `POST / GET / _search / GET {id} / PATCH {id} / DELETE {id}` per resource; JSON merge-patch; **no PUT, no history, no transaction Bundle, no Binary** ([03](03-fhir-server-capabilities.md)).
3. **Search is a strength** – full R4 parameters per resource; unsupported are `_text`, `_content`, `_has`, `_tag`, `_source`, `_security`, `_profile`, `_list`, `_type`, `_filter`. **Quantity search does no unit conversion**, so store canonical units.
4. **Tenancy is strict** (org from token; cross-org = 404) → shapes where the vault, the doctor directory and hospital data live ([01 §5](01-architecture-and-scope.md), [05 G6](05-fhir-server-gaps.md)).
5. **One user ↔ one Patient per org** → family/child profiles need PHA-side delegation ([05 G7](05-fhir-server-gaps.md)).
6. **High-frequency wearable data must not be stored as one Observation per sample** – keep a time-series store and send aggregates/events to FHIR ([04 §8](04-feature-to-fhir-mapping.md)).
7. **Safety-critical logic must be deterministic and reviewed** (paediatric dosing, interactions, red flags, emergency detection), not LLM-generated ([06 §[J]](06-pha-backend-build-scope.md)).
8. **Data import from other EMRs** (ABHA/ABDM, MyChart/SMART, NHS, EU Patient Summary) is a first-class backend module: fetch → map → rewrite references → de-duplicate → Provenance → store in this FHIR server ([04 §9](04-feature-to-fhir-mapping.md), [06 §[D]](06-pha-backend-build-scope.md)).

---

## 4. Method, evidence and caveats

- **UI side:** read all Dart files under `app/lib` (screens, sub-screens, providers, models, widgets, A2UI payloads, health-record flow, onboarding/auth).
- **FHIR side:** read routers, the search parser/registry, config, terminology router/docs, `CLAUDE.md`, `docs/resource-status.md`, `docs/search-architecture/pending-search-capabilities.md`, `terminology_data/README.md`. Nothing was executed against a running server.
- **Items marked *(verify)*** are inferred or from general knowledge and should be confirmed: exact LOINC/RxNorm/CVX codes, ABHA/NHS identifier system URIs, GP Connect FHIR version, terminology field-binding strictness, `_lastUpdated` sorting, exact route spellings for less-common resources (check `/openapi.json`).
- `hms/fhir-server/docs/fhir-server-comprehensive-analysis.md` is out of date (2026-05-30); this report relies on newer sources.
- This report contains no model/prompt design for the agents, no UI redesign, and nothing about IAM.

## 5. Document map

```
docs/
└── pha-backend-analysis/
    ├── README.md                         ← you are here
    ├── 01-architecture-and-scope.md
    ├── 02-ui-feature-inventory.md
    ├── 03-fhir-server-capabilities.md
    ├── 04-feature-to-fhir-mapping.md     ← core mapping
    ├── 05-fhir-server-gaps.md
    ├── 06-pha-backend-build-scope.md
    ├── 07-data-contracts-and-examples.md
    └── 08-roadmap-and-open-questions.md
```
