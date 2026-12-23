# 01 · Architecture & Scope

> Part of the [PHA Backend Analysis](README.md). Read this first: it fixes the vocabulary and the boundaries the other files rely on.

## 1. What we are building

The Flutter app in `PHA/app` is a **static UI prototype** (all data is hard-coded or simulated; nothing talks to a server). A separate team will turn it into a real **Personal Health Assistant (PHA)** for patients. This report answers, from a backend developer's point of view:

1. What does every screen need from a backend?
2. Which of that can be served by the **existing FHIR R4 server** (`hms/fhir-server`)?
3. What is **missing in the FHIR server** (and what should we do about it)?
4. What must be **built in a new PHA backend** that sits next to it?

## 2. Target architecture

```
┌──────────────────────────┐
│  PHA Flutter app         │  (iOS / Android / Web)
└────────────┬─────────────┘
             │ HTTPS (app-specific REST + SSE/WebSocket for chat)
┌────────────▼─────────────────────────────────────────────────────────┐
│  PHA BACKEND  (NEW – to be built)                                    │
│  BFF/API · Agent orchestrator · Record-ingestion pipeline ·          │
│  Wearable hub · Care-marketplace · Rules/Clinical-logic ·            │
│  Notifications · Integration adapters · PHA database / object store  │
└───────┬───────────────┬──────────────────────┬───────────────────────┘
        │ FHIR R4 REST  │ OIDC / JWT           │ 3rd-party APIs
┌───────▼────────┐  ┌───▼────────────┐   ┌─────▼─────────────────────────┐
│ FHIR SERVER    │  │ IAM (existing) │   │ ABDM/ABHA · MyChart/Apple ·   │
│ (EXISTS)       │  │ out of scope   │   │ NHS · EU · wearable clouds ·  │
│ source of truth│  └────────────────┘   │ pharmacy · payers · LLM/OCR   │
│ for clinical   │                       └───────────────────────────────┘
│ data           │
└────────────────┘
```

Key points:

- **The app never calls the FHIR server directly.** The FHIR server has CORS disabled (`configs/config.yaml → cors.enabled: false`, comment: "this server has never had a browser-facing caller"), its API is a generic FHIR CRUD/search API, and it deliberately contains no business logic. The FHIR server's own analysis calls itself "the bottom data layer" with "a separate Business Logic Server on top" – the PHA backend is that layer.
- **FHIR server = system of record for clinical data** (patients, observations, medications, documents, appointments, coverage …).
- **PHA backend = everything product-specific**: chat/agents, ingestion, wearables, derived scores, reminders, marketplace, integrations, preferences, notifications.
- **Authentication, authorization, users, roles are out of scope.** IAM already exists. The only touchpoint is the Patient ↔ user link: `PUT/DELETE /patients/{id}/user`, `GET /patients/me`, `POST /patients?link_me=true` (same for practitioners). We treat "who is the caller and which org are they in" as given by the JWT (`sub`, `activeOrganizationId`).

## 3. Legend used in all documents

| Mark | Meaning |
|---|---|
| ✅ **Use** | The FHIR server supports this as-is. Call it from the PHA backend. |
| 🟡 **Use + workaround** | FHIR can hold the data, but a server limitation forces extra work in the PHA backend. |
| 🔴 **Missing** | Not in the FHIR server. Either build in the PHA backend, integrate a third party, or request it from the FHIR team (see [05](05-fhir-server-gaps.md)). |
| 🟣 **PHA-only** | Deliberately *not* stored in FHIR (derived, volatile, or non-clinical). Lives in the PHA database. |

`{FHIR}` in this report = the FHIR base URL `…/api/fhir/v1`.

## 4. Scope boundaries

**In scope:** every feature visible in the prototype (Ask PHA, Manager, Video AI, Devices, Care incl. Records vault / Doctors / Hospitals / Pharmacy / Insurance, onboarding, profile/region/elder mode, family care).

**Out of scope:** IAM (login, SSO, roles, scopes), the Flutter implementation itself, clinician-facing apps (mentioned only where the patient app depends on them), model/prompt design for the agents.

> The prototype's sign-in screens (email/password, Apple/NHS/ABHA/EU SSO, guest) are an IAM concern. Two side effects still reach the backend and are covered where relevant: (a) creating/linking the Patient record at sign-up, (b) *Guest mode* must have **no** server-side clinical data.

## 5. The one architectural decision that needs an owner (tenancy)

The FHIR server is **strictly multi-tenant**: every resource carries a `tenant_id` taken from the token's `activeOrganizationId`; reading another organization's data returns **404**; there is no super-admin bypass; references to resources in another org are rejected with **422**.

Consequences for a consumer health app:

| Question | Impact |
|---|---|
| Where does a patient's own vault live? | Needs a home org (e.g. a "PHA consumer org"). All the patient's resources are in that one org. |
| How do hospital EMR records appear in the app? | They cannot be *read across* orgs. They must be **copied/imported** into the patient's org (the "get from other EMRs and store it in this EMR" idea). Source is tracked with Provenance + identifiers (see [07](07-data-contracts-and-examples.md)). |
| Doctors/hospitals directory (Care tab) | `Practitioner`, `Organization`, `Location`, `Schedule`, `Slot` are org-scoped too. Either (a) onboard network doctors/hospitals as resources inside the PHA org, or (b) the PHA backend keeps a marketplace directory and only mirrors what it needs. |
| Doctor sees patient's summary (pre-visit summary, "Live review") | A doctor in another org cannot read the patient's data. Sharing must be PHA-backend-mediated (snapshot document) or both parties must be in a shared org. |
| Family / proxy access (child "Mia") | One user can be linked to **at most one Patient per org** (422 otherwise). Guardian→child access needs PHA-side delegation (see [04 §Family Care](04-feature-to-fhir-mapping.md)). |

**Recommendation (to confirm with the FHIR/IAM team):** one dedicated *PHA patient org* for consumer vaults, with hospital/doctor data either onboarded into that org or mirrored by the PHA backend. Nothing in this report depends on the exact choice except where flagged "tenancy".

## 6. How the FHIR server is organised (30-second version)

- FastAPI + PostgreSQL, **94 FHIR R4 resources**, each stored whole as JSONB plus a search index.
- Base: `/api/fhir/v1` — `GET /metadata` returns a live CapabilityStatement; `/openapi.json` is the machine contract (the project treats "OpenAPI = MCP contract", which suits the `fhir-mcp` idea in the app README).
- Uniform per-resource API: `POST /{type}`, `GET /{type}` (search), `POST /{type}/_search`, `GET /{type}/{id}`, `PATCH /{type}/{id}` (merge-patch), `DELETE /{type}/{id}`.
- Details and limits: [03 – FHIR server capabilities](03-fhir-server-capabilities.md).
