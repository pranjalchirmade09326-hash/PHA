"""Application configuration for PHA BFF server."""
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    environment: str = "development"
    port: int = 8080
    cors_origins: list[str] = ["*"]
    database_url: str = "sqlite+aiosqlite:///./pha_local.db"

    # Upstream refer/ services
    iam_url: str = "http://localhost:5001"
    fhir_server_url: str = "http://localhost:8000"
    fhir_mcp_url: str = "http://localhost:8002"
    filenest_url: str = "http://localhost:8003"
    filenest_project_id: str = "pha-default"
    hms_url: str = "http://localhost:4000"

    service_bearer_token: str = ""
    http_timeout_seconds: float = 10.0


settings = Settings()
