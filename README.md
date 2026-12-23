# Personal Health Assistant (PHA)

Full-stack Personal Health Assistant platform built with a **Flutter** client (`app/`), a **FastAPI** Backend-for-Frontend (`server/`), and a **FHIR R4** clinical data layer (`refer/fhir-server`).

---

## Repository Layout

```text
PHA/
├── app/                   # Flutter application (iOS / Android / Web / Desktop)
├── server/                # FastAPI PHA Backend (:8080) + SQLAlchemy (Postgres/SQLite)
├── agent-orchestrator/    # Placeholder for AI Agent Orchestrator (team-owned)
├── kestra/                # Placeholder for Kestra Data Pipelines (team-owned)
├── pha-backend-analysis/  # Architecture, FHIR gap analysis, and data contracts
├── scripts/               # Setup helper scripts (setup-refer.ps1)
├── refer/                 # External reference repos (cloned locally via setup-refer.ps1)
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

---

## Useful Commands

### 1. Setup Reference Repos (`refer/`)
```powershell
.\scripts\setup-refer.ps1
```

### 2. Docker Stack (Backend + Postgres + FHIR Server)
```powershell
# Build & start core stack (pha-server, pha-db, fhir-server, fhir-db, fhir-redis)
docker compose up -d --build

# Start optional full profile (adds bezs-iam, filenest-backend, bezs-hms)
docker compose --profile full up -d --build

# Check running containers & logs
docker compose ps
docker compose logs -f pha-server
docker compose logs -f fhir-server

# Stop stack (add -v to reset Postgres volumes)
docker compose down
```
- **PHA Backend Docs:** http://localhost:8080/docs
- **PHA Health Check:** http://localhost:8080/health
- **FHIR R4 Docs:** http://localhost:8000/docs

### 3. Backend Local Dev & Tests (`server/`)
```powershell
cd server
uv sync
uv run pytest -v
uv run uvicorn app.main:app --reload --port 8080
```

### 4. Flutter App (`app/`)
```powershell
cd app
flutter pub get
flutter analyze --no-pub
flutter test

# Run in Chrome (Web)
flutter run -d chrome

# Run on Android Emulator (points to host localhost:8080)
flutter run --dart-define=PHA_API_URL=http://10.0.2.2:8080

# Build Release APK
flutter build apk --release
# Output: app/build/app/outputs/flutter-apk/app-release.apk
```
