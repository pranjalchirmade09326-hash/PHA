"""Ask PHA conversational agent BFF with NeMo Guardrail + FHIR Clinical Context Agent."""
from __future__ import annotations

from typing import Any

from fastapi import APIRouter, Header
from pydantic import BaseModel

from app.agents.fhir_agents import context_agent
from app.agents.guardrails import check_emergency

router = APIRouter(prefix="/chat", tags=["Ask PHA"])


class ChatMessageRequest(BaseModel):
    message: str
    region: str = "US"
    patient_id: str | None = None


@router.post("/sessions/{session_id}/messages")
async def send_chat_message(
    session_id: str,
    body: ChatMessageRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    text = body.message.strip()
    emergency = check_emergency(text, body.region)
    if emergency is not None:
        return {"sessionId": session_id, **emergency}

    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    snapshot = await context_agent.get_clinical_snapshot(
        patient_id=body.patient_id,
        bearer_token=token,
    )

    return {
        "sessionId": session_id,
        "agent": "FHIR Clinical Context & Query Agent",
        "safetyVerified": True,
        "emergency": False,
        "reply": f"Received: '{text}'. Clinical context source: {snapshot['source']}.",
        "contextSource": snapshot["source"],
    }
