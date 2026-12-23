"""Async SQLAlchemy database setup for PHA server (Postgres in Docker, SQLite fallback locally)."""
from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from sqlalchemy import DateTime, Integer, JSON, String, Text, Boolean
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

from app.config import settings

engine = create_async_engine(settings.database_url, echo=False)
AsyncSessionLocal = async_sessionmaker(engine, expire_on_commit=False, class_=AsyncSession)


class Base(DeclarativeBase):
    pass


class HabitRow(Base):
    __tablename__ = "habits"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    title: Mapped[str] = mapped_column(String(255))
    time_label: Mapped[str] = mapped_column(String(32), default="20:00")
    category: Mapped[str] = mapped_column(String(64), default="Wellness")
    completed: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )


class MealRow(Base):
    __tablename__ = "meals"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    name: Mapped[str] = mapped_column(String(255))
    kcal: Mapped[int] = mapped_column(Integer)
    protein_grams: Mapped[int] = mapped_column(Integer)
    time_label: Mapped[str] = mapped_column(String(32), default="Now")
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )


class HydrationRow(Base):
    __tablename__ = "hydration_logs"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    delta_ml: Mapped[int] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )


class VaultRecordRow(Base):
    __tablename__ = "vault_records"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    draft_id: Mapped[str] = mapped_column(String(64), index=True)
    title: Mapped[str] = mapped_column(String(255))
    category: Mapped[str] = mapped_column(String(64))
    report_date: Mapped[str] = mapped_column(String(32))
    facility_name: Mapped[str] = mapped_column(String(255))
    source_label: Mapped[str] = mapped_column(String(128))
    file_name: Mapped[str | None] = mapped_column(String(255), nullable=True)
    fhir_mode: Mapped[str] = mapped_column(String(64), default="local-fallback")
    payload: Mapped[dict[str, Any]] = mapped_column(JSON)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc)
    )


class DeviceTokenRow(Base):
    __tablename__ = "device_push_tokens"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    patient_id: Mapped[str] = mapped_column(String(64), index=True)
    platform: Mapped[str] = mapped_column(String(32))
    token: Mapped[str] = mapped_column(Text)


class FamilyLinkRow(Base):
    __tablename__ = "family_links"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    guardian_user_id: Mapped[str] = mapped_column(String(64), index=True)
    child_patient_id: Mapped[str] = mapped_column(String(64))
    child_name: Mapped[str] = mapped_column(String(128))
    relationship: Mapped[str] = mapped_column(String(64), default="parent")


async def init_db() -> None:
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
