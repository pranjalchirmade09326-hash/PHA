"""Auth BFF endpoints delegating to refer/bezs-iam + linking FHIR Patient."""
from __future__ import annotations

import time
from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel, EmailStr

from app.clients.fhir_client import fhir_client
from app.clients.iam_client import iam_client

router = APIRouter(prefix="/auth", tags=["Auth"])


class SignInRequest(BaseModel):
    email: EmailStr
    password: str
    country: str = "US"


class SignUpRequest(BaseModel):
    full_name: str
    email: EmailStr
    password: str
    phone: str | None = None
    country: str = "US"


class AuthUserResponse(BaseModel):
    id: str
    full_name: str
    email: str
    phone: str | None = None
    is_guest: bool = False
    patient_id: str | None = None
    access_token: str | None = None
    iam_source: str = "local-dev"


@router.post("/sign-in", response_model=AuthUserResponse)
async def sign_in(body: SignInRequest) -> AuthUserResponse:
    if len(body.password) < 6:
        raise HTTPException(status_code=422, detail="Password must be at least 6 characters.")

    iam_resp = await iam_client.sign_in_email(body.email, body.password)
    token: str | None = None
    user_id = f"usr_{int(time.time() * 1000)}"
    full_name = body.email.split("@")[0].capitalize() or "PHA Member"
    iam_source = "local-dev"

    if iam_resp:
        iam_source = "bezs-iam"
        token = iam_resp.get("token") or iam_resp.get("session", {}).get("token")
        user_obj = iam_resp.get("user") or {}
        user_id = str(user_obj.get("id") or user_id)
        full_name = str(user_obj.get("name") or full_name)

    patient = await fhir_client.get_or_create_patient_me(
        token=token,
        full_name=full_name,
        email=body.email,
        country=body.country,
    )
    patient_id = str(patient["id"]) if patient and patient.get("id") else None

    return AuthUserResponse(
        id=user_id,
        full_name=full_name,
        email=body.email,
        patient_id=patient_id,
        access_token=token,
        iam_source=iam_source,
    )


@router.post("/sign-up", response_model=AuthUserResponse)
async def sign_up(body: SignUpRequest) -> AuthUserResponse:
    if not body.full_name.strip() or len(body.password) < 6:
        raise HTTPException(status_code=422, detail="Full name and 6+ char password required.")

    iam_resp = await iam_client.sign_up_email(body.full_name.strip(), body.email, body.password)
    token: str | None = None
    user_id = f"usr_{int(time.time() * 1000)}"
    iam_source = "local-dev"

    if iam_resp:
        iam_source = "bezs-iam"
        token = iam_resp.get("token") or iam_resp.get("session", {}).get("token")
        user_obj = iam_resp.get("user") or {}
        user_id = str(user_obj.get("id") or user_id)

    patient = await fhir_client.get_or_create_patient_me(
        token=token,
        full_name=body.full_name.strip(),
        email=body.email,
        phone=body.phone,
        country=body.country,
    )
    patient_id = str(patient["id"]) if patient and patient.get("id") else None

    return AuthUserResponse(
        id=user_id,
        full_name=body.full_name.strip(),
        email=body.email,
        phone=body.phone,
        patient_id=patient_id,
        access_token=token,
        iam_source=iam_source,
    )


@router.post("/guest", response_model=AuthUserResponse)
async def guest_session() -> AuthUserResponse:
    """Guest mode has NO server-side FHIR clinical data."""
    return AuthUserResponse(
        id="guest_local",
        full_name="Guest User",
        email="guest@pha.local",
        is_guest=True,
        patient_id=None,
        iam_source="guest",
    )


@router.get("/me")
async def get_me(authorization: str | None = Header(default=None)) -> dict:
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    session = await iam_client.get_session(token) if token else None
    patient = await fhir_client.search("patients/me", token=token) if token else None
    return {
        "authenticated": session is not None,
        "session": session,
        "patient": patient,
    }
