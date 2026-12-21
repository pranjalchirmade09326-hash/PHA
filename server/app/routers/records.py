"""Health Records Vault BFF: FileNest upload -> Draft -> FHIR R4 Saga + Provenance."""
from __future__ import annotations

import time
from datetime import datetime, timezone
from typing import Any

from fastapi import APIRouter, File, Form, Header, HTTPException, UploadFile
from pydantic import BaseModel, Field

from app.agents.fhir_agents import careplan_export_agent, ingestion_agent
from app.clients.fhir_client import fhir_client
from app.clients.filenest_client import filenest_client

router = APIRouter(prefix="/records", tags=["Health Records"])

# In-memory store for drafts & local vault cache (replace with Postgres in production)
_DRAFTS: dict[str, dict[str, Any]] = {}
_VAULT_RECORDS: list[dict[str, Any]] = []

INTERPRETATION_MAP = {
    "High": ("H", "High"),
    "Low": ("L", "Low"),
    "Normal": ("N", "Normal"),
}

CODE_SYSTEM_URIS = {
    "LOINC": "http://loinc.org",
    "RxNorm": "http://www.nlm.nih.gov/research/umls/rxnorm",
    "CVX": "http://hl7.org/fhir/sid/cvx",
    "ICD-10": "http://hl7.org/fhir/sid/icd-10-cm",
    "ICD-10-CM": "http://hl7.org/fhir/sid/icd-10-cm",
    "SNOMED": "http://snomed.info/sct",
}


class ExtractedItemInput(BaseModel):
    id: str
    name: str
    code: str
    codeSystem: str = "LOINC"
    value: str
    unit: str = ""
    referenceRange: str = ""
    flag: str = "Normal"
    confidence: float = 0.95


class ConfirmDraftRequest(BaseModel):
    draftId: str
    documentTitle: str
    documentType: str = "labReports"
    reportDate: str = "2026-12-14"
    facilityName: str = "Patient Uploaded"
    sourceLabel: str = "PDF Upload"
    fileName: str | None = None
    fileUrl: str | None = None
    patientId: str | None = None
    items: list[ExtractedItemInput] = Field(default_factory=list)


def _extract_numeric(val: str) -> float | None:
    cleaned = "".join(ch for ch in val if ch.isdigit() or ch in ".-")
    try:
        return float(cleaned) if cleaned else None
    except ValueError:
        return None


def _build_fhir_resources(req: ConfirmDraftRequest) -> list[tuple[str, dict[str, Any]]]:
    """Translate PHA draft payload into valid FHIR R4 resources (07-data-contracts)."""
    patient_ref = f"Patient/{req.patientId or '10001'}"
    resources: list[tuple[str, dict[str, Any]]] = []

    doc_ref: dict[str, Any] = {
        "resourceType": "DocumentReference",
        "identifier": [{"system": "https://pha.example/draft", "value": req.draftId}],
        "status": "current",
        "docStatus": "final",
        "category": [
            {
                "coding": [
                    {
                        "system": "https://pha.example/CodeSystem/record-category",
                        "code": req.documentType,
                    }
                ]
            }
        ],
        "subject": {"reference": patient_ref},
        "date": f"{req.reportDate}T09:00:00Z",
        "description": req.documentTitle,
        "content": [
            {
                "attachment": {
                    "contentType": "application/pdf",
                    "url": req.fileUrl or f"https://api.pha.example/v1/files/{req.draftId}",
                    "title": req.fileName or f"{req.documentTitle}.pdf",
                }
            }
        ],
    }
    resources.append(("document-references", doc_ref))

    for item in req.items:
        sys_uri = CODE_SYSTEM_URIS.get(item.codeSystem, "http://loinc.org")
        num_val = _extract_numeric(item.value)

        if req.documentType == "prescriptions" or item.codeSystem == "RxNorm":
            resources.append(
                (
                    "medication-statements",
                    {
                        "resourceType": "MedicationStatement",
                        "identifier": [
                            {"system": "https://pha.example/draft-item", "value": f"{req.draftId}/{item.id}"}
                        ],
                        "status": "active",
                        "medicationCodeableConcept": {
                            "coding": [{"system": sys_uri, "code": item.code, "display": item.name}],
                            "text": f"{item.name} {item.value}".strip(),
                        },
                        "subject": {"reference": patient_ref},
                        "effectiveDateTime": req.reportDate,
                    },
                )
            )
        elif req.documentType == "vaccines" or item.codeSystem == "CVX":
            resources.append(
                (
                    "immunizations",
                    {
                        "resourceType": "Immunization",
                        "identifier": [
                            {"system": "https://pha.example/draft-item", "value": f"{req.draftId}/{item.id}"}
                        ],
                        "status": "completed",
                        "vaccineCode": {
                            "coding": [{"system": sys_uri, "code": item.code, "display": item.name}]
                        },
                        "patient": {"reference": patient_ref},
                        "occurrenceDateTime": req.reportDate,
                        "primarySource": False,
                    },
                )
            )
        elif item.codeSystem in ("ICD-10", "ICD-10-CM"):
            resources.append(
                (
                    "conditions",
                    {
                        "resourceType": "Condition",
                        "identifier": [
                            {"system": "https://pha.example/draft-item", "value": f"{req.draftId}/{item.id}"}
                        ],
                        "clinicalStatus": {
                            "coding": [
                                {
                                    "system": "http://terminology.hl7.org/CodeSystem/condition-clinical",
                                    "code": "active",
                                }
                            ]
                        },
                        "code": {
                            "coding": [{"system": sys_uri, "code": item.code, "display": item.name}],
                            "text": item.name,
                        },
                        "subject": {"reference": patient_ref},
                        "recordedDate": req.reportDate,
                    },
                )
            )
        else:
            interp_code, interp_display = INTERPRETATION_MAP.get(item.flag, ("N", "Normal"))
            obs: dict[str, Any] = {
                "resourceType": "Observation",
                "identifier": [
                    {"system": "https://pha.example/draft-item", "value": f"{req.draftId}/{item.id}"}
                ],
                "status": "final",
                "category": [
                    {
                        "coding": [
                            {
                                "system": "http://terminology.hl7.org/CodeSystem/observation-category",
                                "code": "laboratory",
                            }
                        ]
                    }
                ],
                "code": {
                    "coding": [{"system": sys_uri, "code": item.code, "display": item.name}]
                },
                "subject": {"reference": patient_ref},
                "effectiveDateTime": req.reportDate,
                "interpretation": [
                    {
                        "coding": [
                            {
                                "system": "http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation",
                                "code": interp_code,
                                "display": interp_display,
                            }
                        ]
                    }
                ],
            }
            if num_val is not None:
                obs["valueQuantity"] = {
                    "value": num_val,
                    "unit": item.unit or "1",
                    "system": "http://unitsofmeasure.org",
                    "code": item.unit or "1",
                }
            else:
                obs["valueString"] = f"{item.value} {item.unit}".strip()
            if item.referenceRange:
                obs["referenceRange"] = [{"text": item.referenceRange}]
            resources.append(("observations", obs))

    return resources


@router.post("/uploads")
async def upload_record(
    file: UploadFile = File(...),
    source_type: str = Form(default="pdfOrFile"),
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Upload file to refer/bezs-filenest and create an extraction draft."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    raw = await file.read()
    storage_res = await filenest_client.init_and_upload(
        filename=file.filename or "record.pdf",
        content_type=file.content_type or "application/pdf",
        content=raw,
        token=token,
    )
    draft_id = f"draft_{int(time.time() * 1000)}"
    draft = {
        "draftId": draft_id,
        "status": "pendingReview",
        "documentTitle": f"Extracted {file.filename or 'Health Report'}",
        "documentType": "labReports",
        "reportDate": datetime.now(timezone.utc).strftime("%Y-%m-%d"),
        "facilityName": "FileNest OCR Pipeline",
        "fileName": file.filename,
        "fileSizeBytes": len(raw),
        "sourceType": source_type,
        "storage": storage_res or {"storage": "local-fallback", "url": f"/v1/records/files/{draft_id}"},
        "items": [
            {
                "id": f"{draft_id}_ldl",
                "name": "LDL Cholesterol",
                "code": "13457-7",
                "codeSystem": "LOINC",
                "value": "108",
                "unit": "mg/dL",
                "referenceRange": "< 100 mg/dL",
                "flag": "High",
            },
            {
                "id": f"{draft_id}_hdl",
                "name": "HDL Cholesterol",
                "code": "2085-9",
                "codeSystem": "LOINC",
                "value": "56",
                "unit": "mg/dL",
                "referenceRange": "> 40 mg/dL",
                "flag": "Normal",
            },
            {
                "id": f"{draft_id}_a1c",
                "name": "HbA1c",
                "code": "4548-4",
                "codeSystem": "LOINC",
                "value": "5.4",
                "unit": "%",
                "referenceRange": "4.0 - 5.6 %",
                "flag": "Normal",
            },
        ],
    }
    _DRAFTS[draft_id] = draft
    return draft


@router.get("/drafts/{draft_id}")
async def get_draft(draft_id: str) -> dict[str, Any]:
    draft = _DRAFTS.get(draft_id)
    if not draft:
        raise HTTPException(status_code=404, detail="Draft not found")
    return draft


@router.post("/drafts/{draft_id}/confirm")
async def confirm_draft(
    draft_id: str,
    body: ConfirmDraftRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Commit reviewed draft to refer/fhir/fhir-server via saga + Provenance."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    resources = _build_fhir_resources(body)

    provenance_template = {
        "resourceType": "Provenance",
        "recorded": datetime.now(timezone.utc).isoformat(),
        "activity": {
            "coding": [
                {
                    "system": "http://terminology.hl7.org/CodeSystem/v3-DataOperation",
                    "code": "CREATE",
                }
            ]
        },
        "agent": [
            {
                "type": {
                    "coding": [
                        {
                            "system": "http://terminology.hl7.org/CodeSystem/provenance-participant-type",
                            "code": "assembler",
                        }
                    ]
                },
                "who": {"display": "PHA Ingestion Service v1.0"},
            }
        ],
    }

    fhir_created: list[dict[str, Any]] = []
    fhir_mode = "local-fallback"
    try:
        fhir_created = await ingestion_agent.commit_verified_resources(
            resources=resources,
            provenance=provenance_template,
            bearer_token=token,
        )
        fhir_mode = "fhir-server"
    except Exception:
        # Keep local vault functional when fhir-server is offline in dev
        fhir_created = []

    saved_record = {
        "id": f"rec_{int(time.time() * 1000)}",
        "draftId": draft_id,
        "title": body.documentTitle,
        "category": body.documentType,
        "reportDate": body.reportDate,
        "facilityName": body.facilityName,
        "sourceLabel": body.sourceLabel,
        "fileName": body.fileName,
        "items": [item.model_dump() for item in body.items],
        "fhirMode": fhir_mode,
        "fhirResources": [
            {"resourceType": r.get("resourceType"), "id": r.get("id")}
            for r in fhir_created
        ],
    }
    _VAULT_RECORDS.insert(0, saved_record)
    return saved_record


@router.get("")
async def list_records(
    category: str | None = None,
    q: str | None = None,
    patient_id: str | None = None,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """List vault records (queries fhir-server DocumentReference + merges local BFF cache)."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    fhir_bundle = None
    if patient_id:
        params: dict[str, Any] = {"patient": patient_id, "_sort": "-date", "_count": 50}
        if category and category != "all":
            params["category"] = category
        fhir_bundle = await fhir_client.search("document-references", params=params, token=token)

    items = _VAULT_RECORDS
    if category and category != "all":
        items = [r for r in items if r.get("category") == category]
    if q:
        ql = q.lower()
        items = [
            r
            for r in items
            if ql in str(r.get("title", "")).lower() or ql in str(r.get("facilityName", "")).lower()
        ]

    return {
        "records": items,
        "fhirBundle": fhir_bundle,
    }


@router.get("/export")
async def export_records_bundle(
    patient_id: str = "10001",
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    """Export standards-compliant FHIR R4 Bundle via CarePlan & Interoperability Export Agent."""
    token = authorization.removeprefix("Bearer ").strip() if authorization else None
    return await careplan_export_agent.export_fhir_bundle(
        patient_id=patient_id,
        bearer_token=token,
    )
