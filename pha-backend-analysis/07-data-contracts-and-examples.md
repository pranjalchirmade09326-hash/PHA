# 07 · Data Contracts & Worked Examples

> Part of the [PHA Backend Analysis](README.md). Concrete FHIR R4 payloads the PHA backend would send to the FHIR server, the fixes needed to the prototype's `confirm-write` payload, and the canonical-unit convention.
> All codes are **to be verified** against the server's terminology (`POST /api/v1/terminology/lookup`) and payloads against `POST /api/v1/validate/` before use. Reference ids (`Patient/10001`, …) are illustrative.

## 1. The prototype's `confirm-write` payload vs. what the FHIR server accepts

`HealthRecord.toConfirmWritePayload()` (Flutter) builds:

```json
{
  "resourceType": "Bundle", "type": "transaction",
  "recordId": "rec_1765…",
  "documentReference": { "resourceType": "DocumentReference", "status": "current",
                         "description": "Lipid Panel", "date": "2026-11-28",
                         "custodian": { "display": "Metro Health Diagnostics" } },
  "primaryResourceType": "DiagnosticReport",
  "entries": [ { "resourceType": "Observation",
                 "code": { "coding": [ { "system": "http://loinc.org", "code": "2089-1", "display": "LDL" } ] },
                 "valueString": "112 mg/dL", "interpretation": "High" } ]
}
```

| Problem | Why it matters here | Fix (done by PHA backend, not the app) |
|---|---|---|
| Not a real `Bundle` (`recordId`, `documentReference`, `primaryResourceType`, `entries` are not FHIR) | FHIR server rejects non-FHIR keys with 422; and it has **no transaction endpoint** anyway (G1) | The app sends a *draft confirmation* to the PHA API; the backend creates individual resources |
| `valueString: "112 mg/dL"` | Not searchable/trendable; quantity search needs `valueQuantity` | `valueQuantity {value, unit, system=UCUM, code}` |
| `interpretation: "High"` (string) | R4 `interpretation` is `CodeableConcept[]` | HL7 `v3-ObservationInterpretation` `H/L/N` |
| `entries[].resourceType` forced to one type per record | A lab report must produce `DiagnosticReport` **and** Observations; a discharge summary mixes Condition + Observation (the seed data stores *Resting BP* as a Condition) | Per-item `resourceType` chosen by the extractor; BP → Observation |
| No `subject` / `performer` / dates / reference ranges | Required for useful records; `subject` is mandatory in practice | Backend injects `Patient/{id}`; facility → `Organization` reference or `performer.display` |
| `status` of draft = `savedToFhir` set in client | Source of truth must be the server | Backend sets status after all writes succeed |
| Region-converted values (`region.formatCholesterol`) saved as displayed | Unit drift between regions breaks search/alerts (G8) | Store **canonical unit**; convert only for display |
| Mixed code systems per item (`LOINC`, `RxNorm`, `CVX`, `ICD-10`) are all mapped to LOINC/RxNorm only | CVX/ICD-10 items would be mis-coded | `system` URI per `codeSystem`: LOINC `http://loinc.org`, RxNorm `http://www.nlm.nih.gov/research/umls/rxnorm`, CVX `http://hl7.org/fhir/sid/cvx`, ICD-10-CM `http://hl7.org/fhir/sid/icd-10-cm`, SNOMED `http://snomed.info/sct` |

## 2. Canonical units (store these; convert on display)

| Analyte / measure | LOINC | Canonical UCUM | Display conversions (from prototype) |
|---|---|---|---|
| Total / LDL / HDL / non-HDL / VLDL cholesterol | 2093-3 / 13457-7 (calc) or 2089-1 / 2085-9 / 43396-1 / 13458-5 | `mg/dL` | × 0.02586 → mmol/L |
| Triglycerides | 2571-8 | `mg/dL` | × 0.01129 → mmol/L |
| Glucose (fasting / eAG) | 1558-6 / 27353-2 | `mg/dL` | × 0.0555 → mmol/L |
| HbA1c | 4548-4 | `%` | (IFCC mmol/mol if UK/EU needs it) |
| Weight / height / BMI / body fat | 29463-7 / 8302-2 / 39156-5 / 41982-0 | `kg` / `cm` / `kg/m2` / `%` | lb/in for US display |
| Heart rate / SpO₂ / resp. rate | 8867-4 / 59408-5 / 9279-1 | `/min` / `%` / `/min` | – |
| BP (panel with components) | 85354-9 (8480-6 sys, 8462-4 dia) | `mm[Hg]` | – |
| Temperature | 8310-5 | `Cel` | °F for US display |
| Sleep durations | 93832-4 total, 93831-6 deep, 93829-0 REM, 93830-8 light *(verify)* | `h` or `min` (pick one, document it) | – |

Unit conversion table must live in one backend module (single source of truth) and have unit tests; search on the FHIR side never converts (G8).

## 3. Worked examples (FHIR R4 JSON for `POST {FHIR}/{type}`)

### 3.1 Create the Patient (after IAM sign-up) — `POST {FHIR}/patients?link_me=true`
```json
{
  "resourceType": "Patient",
  "identifier": [
    { "system": "https://healthid.ndhm.gov.in", "value": "91-1234-5678-9012" }
  ],
  "active": true,
  "name": [ { "use": "official", "family": "Raj", "given": ["Naveen"] } ],
  "telecom": [ { "system": "phone", "value": "+91…", "use": "mobile" },
               { "system": "email", "value": "user@example.com" } ],
  "gender": "male",
  "birthDate": "1990-01-01",
  "address": [ { "country": "IN" } ],
  "communication": [ { "language": { "coding": [ { "system": "urn:ietf:bcp:47", "code": "en" } ] }, "preferred": true } ]
}
```
A default MRN identifier is appended by the server if none of type `MR` is sent.

### 3.2 Child as a Patient + guardian — `POST /patients`, then `POST /related-persons`
```json
{ "resourceType": "RelatedPerson", "active": true,
  "patient": { "reference": "Patient/10002" },
  "relationship": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/v3-RoleCode", "code": "PRN", "display": "parent" } ] } ],
  "name": [ { "family": "Raj", "given": ["Naveen"] } ] }
```
(The *access* rule — guardian may act for Patient/10002 — is PHA/IAM logic, not this resource; see G7.)

### 3.3 Original uploaded file — `POST /document-references`
```json
{
  "resourceType": "DocumentReference",
  "identifier": [ { "system": "https://pha.example/upload", "value": "upl_01HX…" } ],
  "status": "current",
  "docStatus": "final",
  "type": { "coding": [ { "system": "http://loinc.org", "code": "11502-2", "display": "Laboratory report" } ] },
  "category": [ { "coding": [ { "system": "https://pha.example/CodeSystem/record-category", "code": "lab-report" } ] } ],
  "subject": { "reference": "Patient/10001" },
  "date": "2026-11-28T09:30:00Z",
  "description": "Lipid Panel (Fasting)",
  "custodian": { "reference": "Organization/190010" },
  "content": [ { "attachment": {
      "contentType": "application/pdf",
      "url": "https://api.pha.example/v1/files/upl_01HX…",
      "title": "lipid_panel.pdf", "size": 183422, "hash": "<base64 sha1>",
      "creation": "2026-11-28" } } ]
}
```
UI "category" filter chips → the custom `record-category` code system (or LOINC doc-type codes) so `GET /document-references?patient=…&category=https://pha.example/CodeSystem/record-category|lab-report` works.

### 3.4 Lab Observation (one per analyte) — `POST /observations`
```json
{
  "resourceType": "Observation",
  "identifier": [ { "system": "https://pha.example/draft-item", "value": "draft_9f2/lp_ldl" } ],
  "status": "final",
  "category": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/observation-category", "code": "laboratory" } ] } ],
  "code": { "coding": [ { "system": "http://loinc.org", "code": "13457-7",
            "display": "Cholesterol in LDL [Mass/volume] in Serum or Plasma by calculation" } ] },
  "subject": { "reference": "Patient/10001" },
  "effectiveDateTime": "2026-11-28",
  "performer": [ { "reference": "Organization/190010" } ],
  "valueQuantity": { "value": 108, "unit": "mg/dL", "system": "http://unitsofmeasure.org", "code": "mg/dL" },
  "interpretation": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation", "code": "H", "display": "High" } ] } ],
  "referenceRange": [ { "high": { "value": 100, "unit": "mg/dL", "system": "http://unitsofmeasure.org", "code": "mg/dL" }, "text": "< 100 mg/dL" } ]
}
```

### 3.5 DiagnosticReport tying them together — `POST /diagnostic-reports`
```json
{
  "resourceType": "DiagnosticReport",
  "identifier": [ { "system": "https://pha.example/draft", "value": "draft_9f2" } ],
  "status": "final",
  "category": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/v2-0074", "code": "LAB" } ] } ],
  "code": { "coding": [ { "system": "http://loinc.org", "code": "24331-1", "display": "Lipid 1996 panel - Serum or Plasma" } ] },
  "subject": { "reference": "Patient/10001" },
  "effectiveDateTime": "2026-11-28",
  "issued": "2026-11-28T09:30:00Z",
  "performer": [ { "reference": "Organization/190010" } ],
  "result": [ { "reference": "Observation/160101" }, { "reference": "Observation/160102" } ],
  "presentedForm": [ { "contentType": "application/pdf", "url": "https://api.pha.example/v1/files/upl_01HX…", "title": "lipid_panel.pdf" } ]
}
```
Vault card badge "DiagnosticReport · 6 Observations" = `result.length`.

### 3.6 Provenance for AI-extracted data — `POST /provenances`
```json
{
  "resourceType": "Provenance",
  "target": [ { "reference": "DiagnosticReport/110050" }, { "reference": "Observation/160101" } ],
  "recorded": "2026-12-14T10:02:11Z",
  "activity": { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/v3-DataOperation", "code": "CREATE" } ] },
  "agent": [
    { "type": { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/provenance-participant-type", "code": "assembler" } ] },
      "who": { "display": "PHA Ingestion Service v1.4 (OCR+LLM)" } },
    { "type": { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/provenance-participant-type", "code": "author" } ] },
      "who": { "reference": "Patient/10001" } }
  ],
  "entity": [ { "role": "source", "what": { "reference": "DocumentReference/320001" } } ]
}
```
Read back with `GET /observations?_id=160101&_revinclude=Provenance:target`.

### 3.7 Prescription / supplement — `POST /medication-statements` (patient-reported) or `/medication-requests` (prescribed)
```json
{
  "resourceType": "MedicationStatement",
  "status": "active",
  "medicationCodeableConcept": { "coding": [ { "system": "http://www.nlm.nih.gov/research/umls/rxnorm", "code": "617314", "display": "Atorvastatin" } ], "text": "Atorvastatin Calcium 10 mg" },
  "subject": { "reference": "Patient/10001" },
  "effectiveDateTime": "2026-11-29",
  "dateAsserted": "2026-12-14T10:02:00Z",
  "informationSource": { "reference": "Patient/10001" },
  "dosage": [ { "text": "10 mg nightly",
                "timing": { "repeat": { "frequency": 1, "period": 1, "periodUnit": "d", "timeOfDay": ["21:00:00"] } },
                "doseAndRate": [ { "doseQuantity": { "value": 10, "unit": "mg", "system": "http://unitsofmeasure.org", "code": "mg" } } ] } ]
}
```
Reminder engine reads `dosage.timing`.

### 3.8 Vaccine — `POST /immunizations`
```json
{
  "resourceType": "Immunization",
  "status": "completed",
  "vaccineCode": { "coding": [ { "system": "http://hl7.org/fhir/sid/cvx", "code": "158", "display": "influenza, injectable, quadrivalent" } ] },
  "patient": { "reference": "Patient/10001" },
  "occurrenceDateTime": "2026-10-02",
  "primarySource": false,
  "reportOrigin": { "text": "Patient-uploaded immunization card" }
}
```
(CVX validation depends on G11.)

### 3.9 Wearable spot reading (BP panel with components) — `POST /observations`
```json
{
  "resourceType": "Observation",
  "status": "final",
  "category": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/observation-category", "code": "vital-signs" } ] } ],
  "code": { "coding": [ { "system": "http://loinc.org", "code": "85354-9", "display": "Blood pressure panel with all children optional" } ] },
  "subject": { "reference": "Patient/10001" },
  "effectiveDateTime": "2026-12-20T07:41:00+05:30",
  "device": { "reference": "Device/630011" },
  "component": [
    { "code": { "coding": [ { "system": "http://loinc.org", "code": "8480-6" } ] },
      "valueQuantity": { "value": 118, "unit": "mmHg", "system": "http://unitsofmeasure.org", "code": "mm[Hg]" } },
    { "code": { "coding": [ { "system": "http://loinc.org", "code": "8462-4" } ] },
      "valueQuantity": { "value": 76, "unit": "mmHg", "system": "http://unitsofmeasure.org", "code": "mm[Hg]" } }
  ]
}
```
Query "systolic > 140 in the last 30 days": `GET /observations?patient=10001&code=85354-9&component-code-value-quantity=8480-6$gt140|http://unitsofmeasure.org|mm[Hg]&date=ge2026-11-20`.

### 3.10 Nightly sleep summary (aggregate, not raw) — `POST /observations`
```json
{
  "resourceType": "Observation", "status": "final",
  "category": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/observation-category", "code": "activity" } ] } ],
  "code": { "coding": [ { "system": "http://loinc.org", "code": "93832-4", "display": "Sleep duration" } ] },
  "subject": { "reference": "Patient/10001" },
  "effectivePeriod": { "start": "2026-12-19T23:12:00+05:30", "end": "2026-12-20T06:54:00+05:30" },
  "device": { "reference": "Device/630010" },
  "valueQuantity": { "value": 7.7, "unit": "h", "system": "http://unitsofmeasure.org", "code": "h" },
  "component": [
    { "code": { "coding": [ { "system": "http://loinc.org", "code": "93831-6", "display": "Deep sleep duration" } ] }, "valueQuantity": { "value": 1.8, "unit": "h", "system": "http://unitsofmeasure.org", "code": "h" } },
    { "code": { "coding": [ { "system": "http://loinc.org", "code": "93829-0", "display": "REM sleep duration" } ] },  "valueQuantity": { "value": 1.9, "unit": "h", "system": "http://unitsofmeasure.org", "code": "h" } },
    { "code": { "coding": [ { "system": "http://loinc.org", "code": "93830-8", "display": "Light sleep duration" } ] }, "valueQuantity": { "value": 4.0, "unit": "h", "system": "http://unitsofmeasure.org", "code": "h" } }
  ]
}
```

### 3.11 Device + usage — `POST /devices`, `POST /device-use-statements`
```json
{ "resourceType": "Device", "status": "active",
  "deviceName": [ { "name": "Smart Health Ring", "type": "user-friendly-name" } ],
  "type": { "text": "Smart ring" },
  "manufacturer": "Oura", "modelNumber": "Gen3",
  "patient": { "reference": "Patient/10001" } }
```
```json
{ "resourceType": "DeviceUseStatement", "status": "active",
  "subject": { "reference": "Patient/10001" },
  "device": { "reference": "Device/630010" },
  "timingPeriod": { "start": "2026-12-01" } }
```

### 3.12 Weight goal — `POST /goals`
```json
{ "resourceType": "Goal", "lifecycleStatus": "active",
  "description": { "text": "Reach 68 kg" },
  "subject": { "reference": "Patient/10001" },
  "startDate": "2026-11-20",
  "target": [ { "measure": { "coding": [ { "system": "http://loinc.org", "code": "29463-7", "display": "Body weight" } ] },
                "detailQuantity": { "value": 68, "unit": "kg", "system": "http://unitsofmeasure.org", "code": "kg" },
                "dueDate": "2027-02-28" } ] }
```

### 3.13 Booking a consult — slot check, then `POST /appointments`, then `PATCH /slots/{id}`
```
GET /api/fhir/v1/practitioner-roles?specialty=http://snomed.info/sct|394579002&active=true&_include=PractitionerRole:practitioner
GET /api/fhir/v1/slots?schedule.actor=PractitionerRole/140020&status=free&start=ge2026-12-21T00:00:00Z&_sort=start&_count=20
```
```json
{ "resourceType": "Appointment", "status": "booked",
  "serviceType": [ { "text": "Cardiology consult" } ],
  "appointmentType": { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/v2-0276", "code": "ROUTINE" } ] },
  "description": "Video telehealth – lipid follow-up",
  "start": "2026-12-21T17:30:00+05:30", "end": "2026-12-21T17:50:00+05:30",
  "slot": [ { "reference": "Slot/220044" } ],
  "participant": [ { "actor": { "reference": "Patient/10001" }, "status": "accepted" },
                   { "actor": { "reference": "PractitionerRole/140020" }, "status": "accepted" } ],
  "supportingInformation": [ { "reference": "Composition/650007" } ] }
```
```
PATCH /api/fhir/v1/slots/220044   {"status":"busy"}      # inside the PHA booking lock
```

### 3.14 Async "Live Human Doctor Review" — `POST /tasks`
```json
{ "resourceType": "Task", "status": "requested", "intent": "order", "priority": "urgent",
  "code": { "text": "Clinician review of AI consultation" },
  "focus": { "reference": "Composition/650007" },
  "for": { "reference": "Patient/10001" },
  "owner": { "reference": "PractitionerRole/140020" },
  "authoredOn": "2026-12-21T09:20:00Z",
  "restriction": { "period": { "end": "2026-12-21T09:30:00Z" } } }
```

### 3.15 Insurance — `POST /coverages`
```json
{ "resourceType": "Coverage", "status": "active",
  "type": { "text": "PPO / HSA-FSA" },
  "subscriber": { "reference": "Patient/10001" },
  "beneficiary": { "reference": "Patient/10001" },
  "payor": [ { "reference": "Organization/190031" } ],
  "period": { "start": "2026-01-01", "end": "2026-12-31" },
  "class": [ { "type": { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/coverage-class", "code": "plan" } ] }, "value": "GOLD-10" } ] }
```

## 4. Terminology calls used by the ingestion pipeline

| Step | Call |
|---|---|
| Find LOINC for "LDL cholesterol" | `GET /api/v1/terminology/search?q=ldl cholesterol&system=http://loinc.org` |
| Confirm a code | `GET /api/v1/terminology/CodeSystem/$validate-code?url=http://loinc.org&code=13457-7` |
| Map ICD-10 ⇄ SNOMED | `POST /api/v1/terminology/ConceptMap/$translate` |
| Expand a value set (e.g. observation interpretation) | `GET /api/v1/terminology/ValueSet/$expand?url=…` |
| Pre-flight a payload | `POST /api/v1/validate/` (body = resource) → `OperationOutcome` |

## 5. Idempotency & provenance conventions (recommended)

- Every PHA-created resource carries `identifier` = `{system: "https://pha.example/<kind>", value: "<draft/upload/item id>"}`.
- Before create on retry: `GET /{type}?identifier=https://pha.example/<kind>|<value>`.
- One `Provenance` per commit (targets = all created resources, entity = source `DocumentReference`).
- Never hard-delete clinical resources the patient saw; PATCH `status` to `entered-in-error` (where the resource has it) and keep the audit trail.
