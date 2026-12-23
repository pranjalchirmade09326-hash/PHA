# 02 · UI Feature Inventory (what the prototype shows)

> Part of the [PHA Backend Analysis](README.md). This file only **describes the UI** – derived from reading every screen under `app/lib`. Mapping to backend is in [04](04-feature-to-fhir-mapping.md).

**Status of the prototype:** pure front end. State lives in Riverpod notifiers and `StatefulWidget` fields; data comes from `PhaStaticData` (hard-coded) and `HealthRecordsNotifier._seedRecords()`. Sign-in is simulated (`AuthNotifier` accepts any email + 6-char password). OCR/AI extraction is simulated with timers. Camera/mic work only in the web build. **No HTTP calls exist.**

## 0. App shell

| Element | Behaviour |
|---|---|
| Bottom nav | 5 items: **Ask PHA**, **Manager**, **Video AI** (centre button), **Devices**, **Care** |
| Header | PHA logo, region badge (US/IN/UK/EU), "Live" video button, profile avatar |
| Profile modal | Shortcut to Health Records vault, user name/email, region switcher, **Elder Mode** toggle, Setup/Onboarding, Sign out / Sign in (guest) |
| Region (`PhaRegion`) | `US/Global (911)`, `IN/ABHA (108)`, `UK/NHS (999)`, `EU/EHIC (112)`; drives emergency number, insurance scheme, mg/dL vs mmol/L, which health-record sync source is offered |
| Elder Mode | Larger type/targets, "Direct Video Health Call" banner on Ask PHA |

## 1. Auth & onboarding *(IAM owns login; data side noted)*

- Sign in / Sign up (name, email, phone-or-ABHA-mobile, password), SSO buttons (ABHA, Apple/MyChart, NHS Login, EU Digital Identity), Continue as Guest.
- 3-step onboarding: (1) choose care region, (2) Elder Mode, (3) connect wearable, link regional Health ID (ABHA/MyChart/NHS/EU), **Upload Past Records**.

## 2. Ask PHA (tab 1) – conversational health agent

| Feature | Detail |
|---|---|
| Hero card | Greeting, resting HR, sleep, **Health Score 88** (tap → breakdown) |
| Quick actions | Video Consult, Scan Meds, Lab Report, Family Care (pre-fills a prompt) |
| State bus strip | chips: Recovery 88 · Stress Low · Records Synced · Memory Active |
| Chat | Multi-agent answers with agent badges (Data & Sleep Coach, Lab & Biomarker Specialist, Medication Safety Specialist, FHIR Ingestion Specialist, Safety Guard…), "Safety Verified" badge, **New Topic**, suggested prompt chips |
| A2UI cards (agent-driven UI) | `sleep_card` (→ Sleep tab), `fhir_confirm` ("Save to Health Record" human-in-the-loop), `emergency` (call emergency number) |
| Emergency short-circuit | Keywords (chest pain, suicid*, stroke) → emergency card with regional number, bypasses AI |
| Composer | text, **voice input** (browser speech), **attach record** (PDF/scan/gallery) |
| Handoffs | "Ask Human Doctor →" on every answer → Care tab; Record detail → "Ask AI about this report"; Video snapshot saved back into the chat |
| Disclaimer | "AI guidance is for reference only…" |

**Health Score screen:** overall 88 (+4 vs 28-day baseline) + 4 pillars – Sleep & Circadian 89, Cardiac Recovery 88, Activity & Movement 85, Metabolic & Nutrition 90 – each with a one-line evidence string.

## 3. Manager (tab 2) – "AI Health Manager", header chip "Pulse Risk: Low"

### 3.1 Reminders
- Today's habits list (title, time, category e.g. Supplement Adherence, Hydration Monitor, Cardiac Readiness, Sleep & Circadian), tap to complete, % complete bar.
- "Add Proactive Health Reminder" (free text → new habit).
- **Habit Streaks & Adherence** screen: 7-day consistency, weekly adherence %, active streak, adaptive-coaching note (targets scale down on high-stress days).

### 3.2 Weight & Diet
- Current weight (71.4 kg), monthly change, target weight, progress bar.
- Calories eaten/left (daily budget 1,850 kcal), hydration (ml) with +250 ml button.
- Macro bars: protein / carbs / healthy fats vs target.
- Meal log (time, name, kcal, protein), "+ Log meal" button.
- **Meal Plan & Grocery List** screen: daily metabolic plan (4 meals) + smart grocery checklist.

### 3.3 Sleep Analysis
- Last night: duration, score, bed/wake window; **7-day stacked bar** (deep/REM/light); legend with minutes and %.
- **Sleep & Circadian Coach** insight → detail screen: regularity %, sleep debt, avg bedtime/wake, latency, "Tonight's wind-down protocol" checklist.

### 3.4 Family Care (child profile "Mia, 3 yrs")
- Child card (growth percentile, vaccination status).
- **Fever Triage**: sliders for weight & temperature → weight-based paracetamol/ibuprofen dose, high-fever alert at ≥ 39 °C, red-flag list.
- **Child Nutrition**: age-based daily targets (kcal, protein, iron, calcium, fluids) + checklist.
- **Milestones**: immunization calendar (CDC/NHS/IAP; completed/due/scheduled) + developmental milestones + growth percentiles.
- **Rash Visual Check** → opens Video AI.

## 4. Video AI (centre button) – multimodal perception

- Full-screen "call" with live camera (web), overlay frame, status badge, timer.
- 3 modes: **Symptom Check** (skin/throat visual assessment), **Review Meds** (identify medicine label, cross-check active meds), **Lab Report** (OCR a printed lab sheet, normalise units).
- Controls: Mute, **Save to Chat** (or **Save to Record** in Lab mode → FHIR review sheet), End Call.

## 5. Devices (tab 4) – "Open Wearables" hub

- Sync All button; telemetry area chart with HR / SpO₂ / HRV toggle + baseline banner ("within your 28-day rolling baseline").
- **8 device categories** (smart ring, fitness band, smart scale, BP monitor, CGM, smart watch, pulse oximeter, sleep mat) with name, category, latest reading, connected state, Pair / Synced.
- Device detail: status, battery, 24-hour stream chart, sync frequency (15 min background), firmware, encryption note, **Pair & Connect / Disconnect**.

## 6. Care (tab 5) – five sub-tabs + region banner (switch region)

### 6.1 Records (Health Records Vault · FHIR R4) – *the core data feature*
- Upload hero: **Upload Past Records** (PDF/file, scan paper with camera, photo from gallery) and a **regional sync** chip (ABHA/ABDM, MyChart/Apple Health Records, NHS App GP Connect, EU Patient Summary).
- Search box (title, facility, badge, biomarker name) + category chips: **All, Lab Reports, Prescriptions, Discharge Summaries, Imaging, Vaccines**.
- Record cards: title, date · facility, first biomarker preview (unit-converted for region), badges (`DiagnosticReport · 6 Observations`, status).
- **Record detail sheet:** each item with code system+code (LOINC/RxNorm/CVX/ICD-10), value, flag (Normal/High/Low) → "Ask AI About This Report".
- **Ingestion flow (Upload → AI Extracting → Ready to Review → Saved to FHIR):** review sheet to edit document title/type/date/facility and each extracted item's name/value/unit/flag, then **Confirm & Save** or Discard. Sends a `confirm-write` payload (`POST /v1/fhir/confirm-write`).
- Seed records show the intended content: Lipid panel (6 Observations, LOINC), HbA1c + eAG, Annual physical discharge summary (Condition E78.5 ICD-10 + BP), cardio-metabolic prescription (RxNorm Atorvastatin, Vitamin D3), adult immunization card (CVX 158 influenza, 115 Tdap).

### 6.2 Doctors
- Verified specialists, **16 specialty filter chips**, doctor card (name, specialty, hospital, ★ rating, avg reply time), **Consult** → bottom sheet "Live Human Doctor Review": attach latest PHA AI consultation + wearable vitals summary, pick slot (Now ~4 min / Today 14:30 / Today 19:00), confirm.
- **Clinician Handoff & Consult** screen: pre-visit **SBAR-style health summary**, attach digital health summary toggle, Video vs In-Person, time slots, confirm booking.

### 6.3 Hospitals
- Connected hospitals (name, tier, distance, "records connected") → **Register**: department picker, preview of a FHIR `Bundle(type=document)` (Patient, Condition, MedicationStatement, Observation) to share, "Complete Pre-Registration".

### 6.4 Pharmacy
- Refill list (name, dosage/days left, generic note) with **Refill**; detail screen: safety/interaction check, fulfilment (30-min delivery / local pickup), Order.

### 6.5 Insurance
- Region-specific scheme (PPO/HSA-FSA, ABHA/Cashless TPA, NHS/Private, EHIC), "Active Policy", **Quick Coverage Check** (service dropdown → covered? estimated out-of-pocket).

## 7. Cross-cutting behaviours seen in the UI

| Behaviour | Where |
|---|---|
| Human-in-the-loop confirmation before anything is written to the health record | Ask PHA `fhir_confirm`, Records review sheet, Video AI lab mode |
| Region-aware units and codes (mg/dL ↔ mmol/L: ×0.02586 chol, ×0.01129 TG, ×0.0555 glucose) | Records, Ask PHA |
| Safety Guard / emergency override | Ask PHA |
| "Records: Synced", "Memory: Active" (long-term memory) | Ask PHA state bus |
| Voice input, camera, file/gallery pickers | Ask PHA, Video AI, Upload |
| Accessibility (Elder Mode, semantics labels) | Everywhere |
| Guest mode (local preview only) | Auth |
