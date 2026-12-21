"""Smoke tests for PHA BFF endpoints."""
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health_endpoint() -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    data = resp.json()
    assert data["status"] == "ok"
    assert "upstreams" in data


def test_guest_auth() -> None:
    resp = client.post("/v1/auth/guest")
    assert resp.status_code == 200
    data = resp.json()
    assert data["is_guest"] is True
    assert data["patient_id"] is None


def test_emergency_short_circuit() -> None:
    resp = client.post(
        "/v1/chat/sessions/s1/messages",
        json={"message": "I have severe chest pain", "region": "IN"},
    )
    assert resp.status_code == 200
    data = resp.json()
    assert data["emergency"] is True
    assert data["emergencyNumber"] == "108"


def test_confirm_draft_fallback() -> None:
    resp = client.post(
        "/v1/records/drafts/draft_test/confirm",
        json={
            "draftId": "draft_test",
            "documentTitle": "Lipid Panel",
            "documentType": "labReports",
            "reportDate": "2026-12-14",
            "facilityName": "Metro Diagnostics",
            "items": [
                {
                    "id": "ldl",
                    "name": "LDL Cholesterol",
                    "code": "13457-7",
                    "codeSystem": "LOINC",
                    "value": "108",
                    "unit": "mg/dL",
                    "flag": "High",
                }
            ],
        },
    )
    assert resp.status_code == 200
    data = resp.json()
    assert data["title"] == "Lipid Panel"
    assert len(data["items"]) == 1


def test_wearable_rollup_and_export() -> None:
    rollup = client.post(
        "/v1/devices/rollup",
        json={"patient_id": "10001", "resting_hr_mean": 62.5, "spo2_nadir": 96.0},
    )
    assert rollup.status_code == 200
    assert rollup.json()["agent"] == "wearable_rollup_agent"
    assert rollup.json()["createdCount"] == 2

    exported = client.get("/v1/records/export?patient_id=10001")
    assert exported.status_code == 200
    assert exported.json()["resourceType"] == "Bundle"
    assert exported.json()["type"] == "document"


def test_manager_video_and_care_actions() -> None:
    triage = client.post(
        "/v1/manager/family/fever-triage",
        json={"weightKg": 14.0, "temperatureC": 39.2},
    )
    assert triage.status_code == 200
    assert triage.json()["highFeverAlert"] is True
    assert triage.json()["paracetamolDoseMg"] == 210

    vid = client.post("/v1/video/sessions", json={"mode": "Lab Report", "region": "US"})
    assert vid.status_code == 200
    sid = vid.json()["sessionId"]
    analyzed = client.post(f"/v1/video/sessions/{sid}/analyze", json={"mode": "Lab Report"})
    assert analyzed.status_code == 200
    assert "Lipid Panel" in analyzed.json()["finding"]

    consult = client.post(
        "/v1/care/consults",
        json={"doctorName": "Dr. Rao", "specialty": "Cardiology", "slot": "Now (~4 min)"},
    )
    assert consult.status_code == 200
    assert consult.json()["status"] == "booked"

    refill = client.post(
        "/v1/care/pharmacy/refills/Atorvastatin/order",
        json={"medicationName": "Atorvastatin 10 mg"},
    )
    assert refill.status_code == 200
    assert refill.json()["status"] == "confirmed"
