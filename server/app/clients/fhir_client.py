"""Client for refer/fhir-server (FHIR R4 API + Terminology + Validator on port 8000)."""
from __future__ import annotations

from typing import Any

import httpx

from app.config import settings


FHIR_HEADERS = {
    "Accept": "application/fhir+json",
    "Content-Type": "application/fhir+json",
}


class FhirClient:
    def __init__(self, base_url: str | None = None) -> None:
        self.base_url = (base_url or settings.fhir_server_url).rstrip("/")
        self.fhir_prefix = f"{self.base_url}/api/fhir/v1"
        self.terminology_prefix = f"{self.base_url}/api/v1/terminology"
        self.validate_url = f"{self.base_url}/api/v1/validate/"

    def _headers(self, token: str | None = None) -> dict[str, str]:
        headers = dict(FHIR_HEADERS)
        auth_token = token or settings.service_bearer_token
        if auth_token:
            headers["Authorization"] = f"Bearer {auth_token}"
        return headers

    async def health(self) -> dict[str, Any]:
        try:
            async with httpx.AsyncClient(timeout=2.0) as client:
                resp = await client.get(f"{self.base_url}/health")
                return {"reachable": resp.status_code == 200, "status_code": resp.status_code}
        except Exception as exc:
            return {"reachable": False, "error": str(exc)}

    async def get_or_create_patient_me(
        self,
        *,
        token: str | None,
        full_name: str,
        email: str,
        phone: str | None = None,
        country: str = "US",
    ) -> dict[str, Any] | None:
        """Fetch GET /patients/me or create+link via POST /patients?link_me=true."""
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                me_resp = await client.get(
                    f"{self.fhir_prefix}/patients/me",
                    headers=self._headers(token),
                )
                if me_resp.status_code == 200:
                    return me_resp.json()

                parts = full_name.strip().split()
                family = parts[-1] if len(parts) > 1 else (parts[0] if parts else "Member")
                given = parts[:-1] if len(parts) > 1 else [family]
                telecom: list[dict[str, str]] = [{"system": "email", "value": email, "use": "home"}]
                if phone:
                    telecom.append({"system": "phone", "value": phone, "use": "mobile"})

                create_resp = await client.post(
                    f"{self.fhir_prefix}/patients",
                    params={"link_me": "true"},
                    headers=self._headers(token),
                    json={
                        "resourceType": "Patient",
                        "active": True,
                        "name": [{"use": "official", "family": family, "given": given}],
                        "telecom": telecom,
                        "address": [{"country": country}],
                    },
                )
                if create_resp.status_code in (200, 201):
                    return create_resp.json()
        except Exception:
            return None
        return None

    async def create_resource(
        self,
        resource_type_path: str,
        payload: dict[str, Any],
        token: str | None = None,
    ) -> dict[str, Any]:
        """POST /{type} with idempotency check by identifier if present."""
        async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
            identifiers = payload.get("identifier") or []
            if identifiers:
                ident = identifiers[0]
                if ident.get("system") and ident.get("value"):
                    existing = await client.get(
                        f"{self.fhir_prefix}/{resource_type_path}",
                        params={"identifier": f"{ident['system']}|{ident['value']}"},
                        headers=self._headers(token),
                    )
                    if existing.status_code == 200:
                        entries = existing.json().get("entry") or []
                        if entries:
                            return entries[0]["resource"]

            resp = await client.post(
                f"{self.fhir_prefix}/{resource_type_path}",
                headers=self._headers(token),
                json=payload,
            )
            resp.raise_for_status()
            return resp.json()

    async def delete_resource(
        self,
        resource_type_path: str,
        resource_id: str,
        token: str | None = None,
    ) -> None:
        async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
            await client.delete(
                f"{self.fhir_prefix}/{resource_type_path}/{resource_id}",
                headers=self._headers(token),
            )

    async def search(
        self,
        resource_type_path: str,
        params: dict[str, Any] | None = None,
        token: str | None = None,
    ) -> dict[str, Any] | None:
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.get(
                    f"{self.fhir_prefix}/{resource_type_path}",
                    params=params or {},
                    headers=self._headers(token),
                )
                if resp.status_code == 200:
                    return resp.json()
        except Exception:
            return None
        return None

    async def commit_record_saga(
        self,
        *,
        resources: list[tuple[str, dict[str, Any]]],
        provenance_template: dict[str, Any] | None = None,
        token: str | None = None,
    ) -> list[dict[str, Any]]:
        """
        Create multiple FHIR resources in dependency order with compensating deletes on failure.
        Addresses Gap G1 (no transaction Bundle on fhir-server).
        """
        created: list[tuple[str, dict[str, Any]]] = []
        try:
            for path, body in resources:
                res = await self.create_resource(path, body, token=token)
                created.append((path, res))

            if provenance_template and created:
                targets = [
                    {"reference": f"{res['resourceType']}/{res['id']}"}
                    for _, res in created
                    if res.get("resourceType") and res.get("id")
                ]
                if targets:
                    prov_body = dict(provenance_template)
                    prov_body["target"] = targets
                    prov_res = await self.create_resource("provenances", prov_body, token=token)
                    created.append(("provenances", prov_res))
        except Exception:
            for path, res in reversed(created):
                if res.get("id"):
                    try:
                        await self.delete_resource(path, str(res["id"]), token=token)
                    except Exception:
                        pass
            raise

        return [res for _, res in created]

    async def terminology_search(
        self,
        *,
        q: str,
        system: str | None = None,
        token: str | None = None,
    ) -> dict[str, Any] | None:
        """GET /api/v1/terminology/search?q=...&system=..."""
        params: dict[str, Any] = {"q": q}
        if system:
            params["system"] = system
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.get(
                    f"{self.terminology_prefix}/search",
                    params=params,
                    headers=self._headers(token),
                )
                if resp.status_code == 200:
                    return resp.json()
        except Exception:
            return None
        return None

    async def validate_resource(
        self,
        resource: dict[str, Any],
        token: str | None = None,
    ) -> dict[str, Any] | None:
        """POST /api/v1/validate/ -> OperationOutcome."""
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.post(
                    self.validate_url,
                    headers=self._headers(token),
                    json=resource,
                )
                if resp.status_code in (200, 422):
                    return resp.json()
        except Exception:
            return None
        return None


fhir_client = FhirClient()
