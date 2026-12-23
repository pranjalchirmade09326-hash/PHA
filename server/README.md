# PHA Server (BFF & Orchestrator)

FastAPI Backend-for-Frontend sitting between the Flutter app (`../app`) and the reference services (`../refer`).

## Upstream `refer/` Services

| Service | Repo | Default URL | Purpose |
|---|---|---|---|
| `bezs-iam` | `refer/bezs-iam` | `http://localhost:5001` | BetterAuth / OIDC / JWKS auth |
| `fhir-server` | `refer/fhir-server` | `http://localhost:8000` | FHIR R4 clinical system of record (94 resources + terminology + validator) |
| `fhir-mcp` | `refer/fhir/fhir-mcp` | `http://localhost:8002` | MCP tools generated from FHIR OpenAPI |
| `bezs-filenest` | `refer/bezs-filenest/backend` | `http://localhost:8003` | File upload, AV scan, object storage |
| `bezs-hms` | `refer/bezs-hms` | `http://localhost:4000` | Clinician / hospital telemedicine portal |

## Local Development

```powershell
cd d:\PHA\PHA\server
copy .env.example .env
uv sync
uv run uvicorn app.main:app --reload --port 8080
```

Health & upstream status: `http://localhost:8080/health`  
API docs: `http://localhost:8080/docs`
