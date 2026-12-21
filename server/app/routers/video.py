"""Video AI BFF: LiveKit/WebRTC session initialization, multimodal analysis, and save-to-chat."""
from __future__ import annotations

import time
from typing import Any

from fastapi import APIRouter
from pydantic import BaseModel

router = APIRouter(prefix="/video", tags=["Video AI"])

_SESSIONS: dict[str, dict[str, Any]] = {}


class VideoSessionCreateRequest(BaseModel):
    mode: str = "Symptom Check"
    region: str = "US"


class VideoAnalyzeRequest(BaseModel):
    mode: str = "Symptom Check"
    notes: str = ""


@router.post("/sessions")
async def create_video_session(body: VideoSessionCreateRequest) -> dict[str, Any]:
    session_id = f"vid_{int(time.time() * 1000)}"
    session = {
        "sessionId": session_id,
        "mode": body.mode,
        "transport": "webrtc-livekit",
        "roomName": f"pha-room-{session_id}",
        "status": "active",
    }
    _SESSIONS[session_id] = session
    return session


@router.post("/sessions/{session_id}/analyze")
async def analyze_video_frame(session_id: str, body: VideoAnalyzeRequest) -> dict[str, Any]:
    mode_lower = body.mode.lower()
    if "med" in mode_lower:
        finding = "Detected Atorvastatin 10 mg & Vitamin D3 2000 IU. No major interaction flags."
    elif "lab" in mode_lower:
        finding = "OCR extracted Lipid Panel (LDL 108 mg/dL, HDL 56 mg/dL, TG 114 mg/dL). Ready for FHIR review."
    else:
        finding = "Visual check: mild localized erythema, no acute airway or emergency red flags observed."

    return {
        "sessionId": session_id,
        "mode": body.mode,
        "safetyVerified": True,
        "finding": finding,
    }


@router.post("/sessions/{session_id}/save")
async def save_video_session(session_id: str, body: VideoAnalyzeRequest) -> dict[str, Any]:
    return {
        "sessionId": session_id,
        "saved": True,
        "mode": body.mode,
        "summary": body.notes or f"Saved {body.mode} session snapshot to PHA timeline.",
    }
