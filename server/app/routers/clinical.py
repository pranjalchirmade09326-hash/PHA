"""Clinical rules & notification APIs: DDI check, CVX vaccine schedule, WHO/CDC growth, FCM/APNs."""
from __future__ import annotations

from typing import Any

from fastapi import APIRouter
from pydantic import BaseModel, Field

from app.db import AsyncSessionLocal, DeviceTokenRow

router = APIRouter(prefix="/clinical", tags=["Clinical Rules & Notifications"])

KNOWN_INTERACTIONS = {
    ("atorvastatin", "clarithromycin"): ("major", "Clarithromycin increases atorvastatin levels; risk of myopathy."),
    ("atorvastatin", "gemfibrozil"): ("major", "Concurrent use increases rhabdomyolysis risk."),
    ("warfarin", "ibuprofen"): ("major", "NSAIDs increase GI bleeding risk with warfarin."),
    ("metformin", "contrast"): ("moderate", "Hold metformin around iodinated contrast procedures."),
    ("vitamin d3", "atorvastatin"): ("none", "No clinically significant interaction."),
}

IMMUNIZATION_SCHEDULES: dict[str, list[dict[str, str]]] = {
    "US": [
        {"cvx": "158", "vaccine": "Influenza (Quadrivalent)", "status": "due", "window": "Annual"},
        {"cvx": "115", "vaccine": "Tdap", "status": "completed", "window": "Every 10 years"},
        {"cvx": "20", "vaccine": "DTaP (Pediatric)", "status": "scheduled", "window": "4–6 years"},
    ],
    "IN": [
        {"cvx": "158", "vaccine": "Influenza (Quadrivalent)", "status": "due", "window": "Annual (IAP)"},
        {"cvx": "115", "vaccine": "Tdap / Td", "status": "completed", "window": "Booster"},
        {"cvx": "10", "vaccine": "IPV / Polio Booster", "status": "scheduled", "window": "4–5 years (UIP/IAP)"},
    ],
    "UK": [
        {"cvx": "158", "vaccine": "Seasonal Flu (NHS)", "status": "due", "window": "Annual"},
        {"cvx": "20", "vaccine": "4-in-1 Pre-school Booster", "status": "scheduled", "window": "3y 4m (NHS)"},
    ],
    "EU": [
        {"cvx": "158", "vaccine": "Seasonal Influenza", "status": "due", "window": "Annual"},
        {"cvx": "115", "vaccine": "Tdap Booster", "status": "completed", "window": "10-year booster"},
    ],
}


class DdiCheckRequest(BaseModel):
    medications: list[str] = Field(default_factory=list)


class GrowthPercentileRequest(BaseModel):
    ageMonths: int = 36
    weightKg: float = 14.5
    heightCm: float = 96.0


class PushTokenRequest(BaseModel):
    patientId: str = "10001"
    platform: str = "android"
    token: str


@router.post("/ddi-check")
async def check_drug_interactions(body: DdiCheckRequest) -> dict[str, Any]:
    """Deterministic drug-drug interaction check."""
    meds = [m.lower().strip() for m in body.medications if m.strip()]
    findings: list[dict[str, str]] = []
    for i in range(len(meds)):
        for j in range(i + 1, len(meds)):
            a, b = meds[i], meds[j]
            for (k1, k2), (sev, note) in KNOWN_INTERACTIONS.items():
                if (k1 in a and k2 in b) or (k2 in a and k1 in b):
                    if sev != "none":
                        findings.append({"pair": f"{body.medications[i]} + {body.medications[j]}", "severity": sev, "note": note})
    return {
        "checkedCount": len(meds),
        "hasInteractions": len(findings) > 0,
        "interactions": findings,
    }


@router.get("/immunizations/schedule")
async def get_immunization_schedule(region: str = "US") -> dict[str, Any]:
    items = IMMUNIZATION_SCHEDULES.get(region.upper(), IMMUNIZATION_SCHEDULES["US"])
    return {"region": region.upper(), "schedule": items}


@router.post("/growth-percentile")
async def compute_growth_percentile(body: GrowthPercentileRequest) -> dict[str, Any]:
    """Approximate WHO/CDC pediatric growth percentile check (3-yr reference ~14.3 kg, 95 cm)."""
    expected_kg = 8.0 + (body.ageMonths * 0.18)
    ratio = body.weightKg / max(expected_kg, 1.0)
    percentile = max(5, min(95, round(50 * ratio)))
    return {
        "ageMonths": body.ageMonths,
        "weightKg": body.weightKg,
        "heightCm": body.heightCm,
        "weightPercentile": percentile,
        "status": "Within healthy WHO/CDC range" if 10 <= percentile <= 90 else "Follow up with pediatrician",
    }


@router.post("/notifications/register")
async def register_push_token(body: PushTokenRequest) -> dict[str, Any]:
    async with AsyncSessionLocal() as session:
        session.add(DeviceTokenRow(patient_id=body.patientId, platform=body.platform, token=body.token))
        await session.commit()
    return {"registered": True, "patientId": body.patientId, "platform": body.platform}
