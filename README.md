# Personal Health Assistant (PHA)

Full-stack Personal Health Assistant platform built with a **Flutter** client (`app/`), a **FastAPI** Backend-for-Frontend (`server/`), and a **FHIR R4** clinical data layer (`refer/fhir-server`).

---

## Repository Layout

```text
PHA/
├── app/                   # Flutter application (iOS / Android / Web / Desktop)
├── server/                # FastAPI PHA Backend (:8080) + SQLAlchemy (Postgres/SQLite)
├── pha-backend-analysis/  # Architecture, FHIR gap analysis, and data contracts
├── refer/                 # Cloned reference services (gitignored; run via Docker/local)
│   ├── fhir-server/       # FHIR R4 REST API + Terminology + Validator (:8000)
│   ├── bezs-iam/          # BetterAuth OAuth 2.1 / OIDC / JWKS (:5001)
│   ├── bezs-filenest/     # Object storage & AV-scanning file service (:8003)
│   └── bezs-hms/          # Clinician & hospital telemedicine portal (:4000)
├── docker-compose.yml     # Orchestrates pha-server, pha-db, fhir-server, fhir-db, fhir-redis
└── .gitignore
```

---

## Architecture

```text
Flutter App (app/)
   │  HTTPS / REST (/v1/*)
   ▼
PHA Backend (server/ :8080)  ◄──► PostgreSQL (pha-db :5438)
   │
   ├──► FHIR R4 Server (refer/fhir-server :8000)  ◄──► Postgres + Redis
   ├──► IAM (refer/bezs-iam :5001)
   ├──► FileNest (refer/bezs-filenest :8003)
   └──► HMS Portal (refer/bezs-hms :4000)
```

- **Strict Layering:** The Flutter app communicates only with `server/` (`/v1/*`), never directly with `fhir-server`.
- **Resilient Local Mode:** Every client in `server/` and `app/` falls back cleanly when optional upstream services are offline.

---

## Quick Start

### 1. Start Backend + FHIR Stack (Docker)

```powershell
docker compose up -d --build
```

- **PHA Backend API Docs:** http://localhost:8080/docs
- **PHA Health Check:** http://localhost:8080/health
- **FHIR R4 Server Docs:** http://localhost:8000/docs

### 2. Run Backend Tests Locally

```powershell
cd server
uv sync
uv run pytest -v
```

### 3. Run Flutter App

```powershell
cd app
flutter pub get
flutter run -d chrome
```

To point the Flutter app at a custom backend URL:

```powershell
flutter run --dart-define=PHA_API_URL=http://10.0.2.2:8080
```
