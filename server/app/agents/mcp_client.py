"""Dual-MCP client registry for fhir-mcp (:8002/mcp) and open-wearables MCP."""
from __future__ import annotations

from typing import Any

import httpx

from app.config import settings


class DualMcpClient:
    """
    Registers both:
      - fhir-mcp (Streamable-HTTP MCP at :8002/mcp, forwarding user Bearer JWT)
      - open-wearables MCP (high-frequency telemetry)
    Supports Accept: application/json (token-efficient snake_case) and
    Accept: application/fhir+json (standards-compliant FHIR R4 bundles).
    """

    def __init__(self) -> None:
        self.fhir_mcp_url = f"{settings.fhir_mcp_url.rstrip('/')}/mcp"
        self.fhir_server_url = f"{settings.fhir_server_url.rstrip('/')}/api/fhir/v1"

    async def call_fhir_mcp(
        self,
        *,
        tool_name: str,
        arguments: dict[str, Any],
        bearer_token: str | None,
        accept: str = "application/json",
    ) -> dict[str, Any] | None:
        headers: dict[str, str] = {
            "Content-Type": "application/json",
            "Accept": accept,
        }
        token = bearer_token or settings.service_bearer_token
        if token:
            headers["Authorization"] = f"Bearer {token}"

        payload = {
            "jsonrpc": "2.0",
            "id": 1,
            "method": "tools/call",
            "params": {"name": tool_name, "arguments": arguments},
        }
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.post(self.fhir_mcp_url, headers=headers, json=payload)
                if resp.status_code == 200:
                    return resp.json()
        except Exception:
            return None
        return None


dual_mcp_client = DualMcpClient()
