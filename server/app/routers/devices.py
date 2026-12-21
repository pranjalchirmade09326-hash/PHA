"""Devices / Open Wearables BFF + Kestra Wearable-to-FHIR Clinical Rollup webhook."""
from __future__ import annotations

from typing import Any

from fastapi import APIRouter, Header
from pydantic import BaseModel

from app.agents.fhir_agents import wearable_rollup_agent
from app.clients.fhir_client import fhir_client

router = APIRouter(prefix="/devices", tags=["Devices"])


class WearableRollupRequest(BaseModel):
    patient_id: str = "10001"
    resting_hr_mean: float | None = None
    spo2_nadir: float | None = None


@router.get("")
async def list_devices(
    patient_id: str | None = None,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    bundle = None
    if patient_id:
        bundle = await fhir_client.search("devices", params={"patient": patient_id}, token=token)
    return {
        "source": "fhir-server" if bundle else "prototype-fallback",
        "bundle": bundle,
    }


@router.post("/{device_type}/pair")
async def pair_device(device_type: str) -> dict[str, Any]:
    return {"deviceType": device_type, "paired": True, "status": "connected"}


@router.post("/sync")
async def sync_devices() -> dict[str, Any]:
    return {"synced": True, "status": "up-to-date"}


@router.post("/rollup")
async def kestra_wearable_rollup(
    body: WearableRollupRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Kestra-triggered Wearable-to-FHIR Clinical Rollup Agent endpoint."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    return await wearable_rollup_agent.write_nightly_rollup(
        patient_id=body.patient_id,
        resting_hr_mean=body.resting_hr_mean,
        spo2_nadir=body.spo2_nadir,
        bearer_token=token,
    )
