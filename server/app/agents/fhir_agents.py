"""
Four FHIR-native agents for the PHA orchestrator:
  1. FhirContextQueryAgent (read-scoped)
  2. FhirIngestionAgent (write-scoped, HITL A2UI)
  3. WearableRollupAgent (write-scoped, Kestra-triggered)
  4. FhirCarePlanExportAgent (write-scoped + Accept: application/fhir+json export)
"""
from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from app.agents.guardrails import assert_fhir_write_allowed
from app.agents.mcp_client import dual_mcp_client
from app.clients.fhir_client import fhir_client


class FhirContextQueryAgent:
    agent_id = "fhir_context_agent"

    async def get_clinical_snapshot(
        self,
        *,
        patient_id: str | None,
        bearer_token: str | None = None,
    ) -> dict[str, Any]:
        if not patient_id:
            return {"source": "none", "conditions": [], "medications": [], "allergies": [], "observations": []}

        # Prefer fhir-mcp with compact snake_case application/json for token efficiency
        mcp_obs = await dual_mcp_client.call_fhir_mcp(
            tool_name="search_observations",
            arguments={"patient": patient_id, "_sort": "-date", "_count": 10},
            bearer_token=bearer_token,
            accept="application/json",
        )
        if mcp_obs is not None:
            return {"source": "fhir-mcp", "observations": mcp_obs}

        # Fallback to direct fhir-server REST client
        obs = await fhir_client.search(
            "observations",
            params={"patient": patient_id, "_sort": "-date", "_count": 10},
            token=bearer_token,
        )
        meds = await fhir_client.search(
            "medication-statements",
            params={"patient": patient_id, "status": "active"},
            token=bearer_token,
        )
        conds = await fhir_client.search(
            "conditions",
            params={"patient": patient_id, "clinical-status": "active"},
            token=bearer_token,
        )
        allergies = await fhir_client.search(
            "allergy-intolerances",
            params={"patient": patient_id},
            token=bearer_token,
        )
        return {
            "source": "fhir-server" if (obs or meds or conds or allergies) else "offline-cache",
            "observations": obs,
            "medications": meds,
            "conditions": conds,
            "allergies": allergies,
        }


class FhirIngestionAgent:
    agent_id = "fhir_ingestion_agent"

    def build_hitl_a2ui_card(self, draft: dict[str, Any]) -> dict[str, Any]:
        """Never writes unverified extractions silently — emits A2UI confirmation card."""
        return {
            "type": "fhir_confirm",
            "draftId": draft.get("draftId"),
            "title": draft.get("documentTitle", "Extracted Health Record"),
            "itemCount": len(draft.get("items", [])),
            "actionLabel": "Save to Health Record",
        }

    async def commit_verified_resources(
        self,
        *,
        resources: list[tuple[str, dict[str, Any]]],
        provenance: dict[str, Any],
        bearer_token: str | None = None,
    ) -> list[dict[str, Any]]:
        assert_fhir_write_allowed(self.agent_id, bearer_token)
        return await fhir_client.commit_record_saga(
            resources=resources,
            provenance_template=provenance,
            token=bearer_token,
        )


class WearableRollupAgent:
    agent_id = "wearable_rollup_agent"

    async def write_nightly_rollup(
        self,
        *,
        patient_id: str,
        resting_hr_mean: float | None = None,
        spo2_nadir: float | None = None,
        bearer_token: str | None = None,
    ) -> dict[str, Any]:
        assert_fhir_write_allowed(self.agent_id, bearer_token)
        created: list[dict[str, Any]] = []
        now = datetime.now(timezone.utc).isoformat()

        rollups: list[tuple[str, str, float, str]] = []
        if resting_hr_mean is not None:
            rollups.append(("8867-4", "7-day Resting Heart Rate Mean", resting_hr_mean, "/min"))
        if spo2_nadir is not None:
            rollups.append(("59408-5", "Nocturnal SpO2 Nadir", spo2_nadir, "%"))

        for code, display, value, unit in rollups:
            obs = {
                "resourceType": "Observation",
                "status": "final",
                "category": [
                    {
                        "coding": [
                            {
                                "system": "http://terminology.hl7.org/CodeSystem/observation-category",
                                "code": "vital-signs",
                            }
                        ]
                    }
                ],
                "code": {"coding": [{"system": "http://loinc.org", "code": code, "display": display}]},
                "subject": {"reference": f"Patient/{patient_id}"},
                "effectiveDateTime": now,
                "valueQuantity": {
                    "value": value,
                    "unit": unit,
                    "system": "http://unitsofmeasure.org",
                    "code": unit,
                },
            }
            try:
                res = await fhir_client.create_resource("observations", obs, token=bearer_token)
                created.append(res)
            except Exception:
                created.append({"resourceType": "Observation", "status": "queued-local", **obs})

        return {"agent": self.agent_id, "createdCount": len(created), "observations": created}


class FhirCarePlanExportAgent:
    agent_id = "fhir_careplan_agent"

    async def export_fhir_bundle(
        self,
        *,
        patient_id: str,
        bearer_token: str | None = None,
    ) -> dict[str, Any]:
        """Export standards-compliant FHIR R4 Bundle (Accept: application/fhir+json)."""
        obs = await fhir_client.search("observations", params={"patient": patient_id, "_count": 50}, token=bearer_token)
        meds = await fhir_client.search("medication-statements", params={"patient": patient_id}, token=bearer_token)
        conds = await fhir_client.search("conditions", params={"patient": patient_id}, token=bearer_token)

        entries: list[dict[str, Any]] = []
        for bundle in (conds, meds, obs):
            if bundle and isinstance(bundle.get("entry"), list):
                entries.extend(bundle["entry"])

        return {
            "resourceType": "Bundle",
            "type": "document",
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "total": len(entries),
            "entry": entries,
        }


context_agent = FhirContextQueryAgent()
ingestion_agent = FhirIngestionAgent()
wearable_rollup_agent = WearableRollupAgent()
careplan_export_agent = FhirCarePlanExportAgent()
