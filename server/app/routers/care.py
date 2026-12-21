"""Care Network BFF (Doctors, Hospitals, Pharmacy, Insurance) integrating fhir-server & bezs-hms."""
from __future__ import annotations

import time
from typing import Any

from fastapi import APIRouter, Header
from pydantic import BaseModel

from app.clients.fhir_client import fhir_client
from app.config import settings

router = APIRouter(prefix="/care", tags=["Care Network"])


class ConsultBookingRequest(BaseModel):
    doctorName: str
    specialty: str
    slot: str
    mode: str = "Video"
    patientId: str | None = None
    attachSummary: bool = True


class RefillOrderRequest(BaseModel):
    medicationName: str
    fulfillment: str = "30-min Delivery"
    patientId: str | None = None


@router.get("/doctors")
async def list_doctors(
    specialty: str | None = None,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    params: dict[str, Any] = {
        "active": "true",
        "_include": ["PractitionerRole:practitioner", "PractitionerRole:organization"],
        "_count": 50,
    }
    if specialty:
        params["specialty"] = specialty
    bundle = await fhir_client.search("practitioner-roles", params=params, token=token)
    return {
        "source": "fhir-server" if bundle else "prototype-fallback",
        "hmsPortalUrl": settings.hms_url,
        "bundle": bundle,
    }


@router.get("/hospitals")
async def list_hospitals(
    lat: float | None = None,
    lon: float | None = None,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    params: dict[str, Any] = {"_include": "Location:organization", "_count": 25}
    if lat is not None and lon is not None:
        params["near"] = f"{lat}|{lon}|25|km"
    bundle = await fhir_client.search("locations", params=params, token=token)
    return {
        "source": "fhir-server" if bundle else "prototype-fallback",
        "bundle": bundle,
    }


@router.post("/consults")
async def book_consult(
    body: ConsultBookingRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Book a consult (attempts FHIR Appointment creation, falls back to local booking ID)."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    appointment_id = f"appt_{int(time.time() * 1000)}"
    fhir_mode = "local-fallback"
    if body.patientId:
        try:
            created = await fhir_client.create_resource(
                "appointments",
                {
                    "resourceType": "Appointment",
                    "status": "booked",
                    "description": f"{body.mode} consult with {body.doctorName} ({body.specialty}) at {body.slot}",
                    "participant": [{"actor": {"reference": f"Patient/{body.patientId}"}, "status": "accepted"}],
                },
                token=token,
            )
            appointment_id = str(created.get("id") or appointment_id)
            fhir_mode = "fhir-server"
        except Exception:
            pass
    return {
        "appointmentId": appointment_id,
        "status": "booked",
        "doctorName": body.doctorName,
        "slot": body.slot,
        "mode": body.mode,
        "fhirMode": fhir_mode,
        "hmsPortalUrl": settings.hms_url,
    }


@router.post("/pharmacy/refills/{refill_id}/order")
async def order_refill(
    refill_id: str,
    body: RefillOrderRequest,
) -> dict[str, Any]:
    return {
        "orderId": f"rx_{int(time.time() * 1000)}",
        "refillId": refill_id,
        "medicationName": body.medicationName,
        "fulfillment": body.fulfillment,
        "status": "confirmed",
    }


@router.get("/pharmacy/refills")
async def list_refills(
    patient_id: str | None = None,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    bundle = None
    if patient_id:
        bundle = await fhir_client.search(
            "medication-requests",
            params={"patient": patient_id, "status": "active"},
            token=token,
        )
    return {
        "source": "fhir-server" if bundle else "prototype-fallback",
        "bundle": bundle,
    }


@router.post("/consults")
async def book_consult(
    body: ConsultBookingRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Book a consult (attempts FHIR Appointment creation, falls back to local booking ID)."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    appointment_id = f"appt_{int(time.time() * 1000)}"
    fhir_mode = "local-fallback"
    if body.patientId:
        try:
            created = await fhir_client.create_resource(
                "appointments",
                {
                    "resourceType": "Appointment",
                    "status": "booked",
                    "description": f"{body.mode} consult with {body.doctorName} ({body.specialty}) at {body.slot}",
                    "participant": [{"actor": {"reference": f"Patient/{body.patientId}"}, "status": "accepted"}],
                },
                token=token,
            )
            appointment_id = str(created.get("id") or appointment_id)
            fhir_mode = "fhir-server"
        except Exception:
            pass
    return {
        "appointmentId": appointment_id,
        "status": "booked",
        "doctorName": body.doctorName,
        "slot": body.slot,
        "mode": body.mode,
        "fhirMode": fhir_mode,
        "hmsPortalUrl": settings.hms_url,
    }


@router.post("/pharmacy/refills/{refill_id}/order")
async def order_refill(
    refill_id: str,
    body: RefillOrderRequest,
) -> dict[str, Any]:
    return {
        "orderId": f"rx_{int(time.time() * 1000)}",
        "refillId": refill_id,
        "medicationName": body.medicationName,
        "fulfillment": body.fulfillment,
        "status": "confirmed",
    }


@router.get("/coverage")
async def get_coverage(
    patient_id: str | None = None,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    bundle = None
    if patient_id:
        bundle = await fhir_client.search(
            "coverages",
            params={"patient": patient_id, "status": "active"},
            token=token,
        )
    return {
        "source": "fhir-server" if bundle else "prototype-fallback",
        "bundle": bundle,
    }


@router.post("/consults")
async def book_consult(
    body: ConsultBookingRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Book a consult (attempts FHIR Appointment creation, falls back to local booking ID)."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    appointment_id = f"appt_{int(time.time() * 1000)}"
    fhir_mode = "local-fallback"
    if body.patientId:
        try:
            created = await fhir_client.create_resource(
                "appointments",
                {
                    "resourceType": "Appointment",
                    "status": "booked",
                    "description": f"{body.mode} consult with {body.doctorName} ({body.specialty}) at {body.slot}",
                    "participant": [{"actor": {"reference": f"Patient/{body.patientId}"}, "status": "accepted"}],
                },
                token=token,
            )
            appointment_id = str(created.get("id") or appointment_id)
            fhir_mode = "fhir-server"
        except Exception:
            pass
    return {
        "appointmentId": appointment_id,
        "status": "booked",
        "doctorName": body.doctorName,
        "slot": body.slot,
        "mode": body.mode,
        "fhirMode": fhir_mode,
        "hmsPortalUrl": settings.hms_url,
    }


@router.post("/pharmacy/refills/{refill_id}/order")
async def order_refill(
    refill_id: str,
    body: RefillOrderRequest,
) -> dict[str, Any]:
    return {
        "orderId": f"rx_{int(time.time() * 1000)}",
        "refillId": refill_id,
        "medicationName": body.medicationName,
        "fulfillment": body.fulfillment,
        "status": "confirmed",
    }
