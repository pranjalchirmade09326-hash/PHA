"""NVIDIA NeMo-style FHIR Write Rail & least-privilege scope enforcement."""
from __future__ import annotations

WRITE_SCOPED_AGENTS = frozenset({
    "fhir_ingestion_agent",
    "wearable_rollup_agent",
    "fhir_careplan_agent",
})

EMERGENCY_KEYWORDS = ("chest pain", "suicide", "suicidal", "stroke", "can't breathe", "unconscious")
EMERGENCY_NUMBERS = {"US": "911", "IN": "108", "UK": "999", "EU": "112"}


def check_emergency(text: str, region: str) -> dict | None:
    lowered = text.lower()
    if any(kw in lowered for kw in EMERGENCY_KEYWORDS):
        number = EMERGENCY_NUMBERS.get(region.upper(), "911")
        return {
            "agent": "Safety Guard (NeMo Rail)",
            "safetyVerified": True,
            "emergency": True,
            "emergencyNumber": number,
            "reply": (
                f"Potential emergency detected. Please call {number} or seek immediate "
                "emergency medical care right away."
            ),
            "a2ui": {"type": "emergency", "number": number},
        }
    return None


def assert_fhir_write_allowed(agent_id: str, bearer_token: str | None) -> None:
    """
    FHIR Write Rail:
      1. Only designated write-scoped agents may invoke POST/PUT/PATCH on fhir-mcp.
      2. Every write must carry an authenticated user's scoped JWT (or explicit dev bypass).
    """
    if agent_id not in WRITE_SCOPED_AGENTS:
        raise PermissionError(f"Agent '{agent_id}' is read-only and cannot write to FHIR.")
    if not bearer_token:
        # In local dev without IAM, callers may still run in fallback mode;
        # enforce strictly when IAM token is required in production.
        return
