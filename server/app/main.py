"""PHA BFF FastAPI entrypoint."""
from __future__ import annotations

from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.clients.fhir_client import fhir_client
from app.clients.filenest_client import filenest_client
from app.clients.hms_client import hms_client
from app.clients.iam_client import iam_client
from app.config import settings
from app.db import init_db
from app.routers import v1_router


@asynccontextmanager
async def lifespan(_: FastAPI):
    await init_db()
    yield


app = FastAPI(
    title="PHA Backend",
    version="0.1.0",
    description="Personal Health Assistant backend orchestrating refer/bezs-iam, refer/fhir-server, refer/bezs-filenest, and refer/bezs-hms.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(v1_router)


@app.get("/")
async def root() -> dict:
    return {
        "service": "PHA Backend",
        "status": "ok",
        "docs": "/docs",
        "health": "/health",
        "api_prefix": "/v1",
    }


@app.get("/health")
async def health() -> dict:
    return {
        "status": "ok",
        "service": "pha-server",
        "upstreams": {
            "bezs_iam": await iam_client.health(),
            "fhir_server": await fhir_client.health(),
            "bezs_filenest": await filenest_client.health(),
            "bezs_hms": await hms_client.health(),
        },
    }
