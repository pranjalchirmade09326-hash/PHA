"""Manager BFF: Postgres/SQLite-backed Habits, Nutrition/Hydration, and deterministic Pediatric Fever Triage."""
from __future__ import annotations

import time
from typing import Any

from fastapi import APIRouter
from pydantic import BaseModel
from sqlalchemy import func, select

from app.db import AsyncSessionLocal, HabitRow, HydrationRow, MealRow

router = APIRouter(prefix="/manager", tags=["Manager"])


class HabitCreateRequest(BaseModel):
    title: str
    timeLabel: str = "20:00"
    category: str = "Wellness"


class MealCreateRequest(BaseModel):
    name: str
    kcal: int
    proteinGrams: int
    timeLabel: str = "Now"


class HydrationAddRequest(BaseModel):
    deltaMl: int = 250


class FeverTriageRequest(BaseModel):
    weightKg: float
    temperatureC: float
    ageMonths: int = 36


@router.get("/habits")
async def list_habits() -> dict[str, Any]:
    async with AsyncSessionLocal() as session:
        rows = (await session.execute(select(HabitRow).order_by(HabitRow.created_at))).scalars().all()
        return {
            "habits": [
                {
                    "id": r.id,
                    "title": r.title,
                    "timeLabel": r.time_label,
                    "category": r.category,
                    "completed": r.completed,
                }
                for r in rows
            ]
        }


@router.post("/habits")
async def add_habit(body: HabitCreateRequest) -> dict[str, Any]:
    hid = f"hab_{int(time.time() * 1000)}"
    async with AsyncSessionLocal() as session:
        row = HabitRow(
            id=hid,
            title=body.title.strip(),
            time_label=body.timeLabel,
            category=body.category,
            completed=False,
        )
        session.add(row)
        await session.commit()
    return {
        "id": hid,
        "title": body.title.strip(),
        "timeLabel": body.timeLabel,
        "category": body.category,
        "completed": False,
    }


@router.post("/habits/{habit_id}/toggle")
async def toggle_habit(habit_id: str, completed: bool = True) -> dict[str, Any]:
    async with AsyncSessionLocal() as session:
        row = await session.get(HabitRow, habit_id)
        if row:
            row.completed = completed
            await session.commit()
    return {"id": habit_id, "completed": completed}


@router.post("/nutrition/meals")
async def log_meal(body: MealCreateRequest) -> dict[str, Any]:
    mid = f"meal_{int(time.time() * 1000)}"
    async with AsyncSessionLocal() as session:
        session.add(
            MealRow(
                id=mid,
                name=body.name.strip(),
                kcal=body.kcal,
                protein_grams=body.proteinGrams,
                time_label=body.timeLabel,
            )
        )
        await session.commit()
    return {
        "id": mid,
        "name": body.name.strip(),
        "kcal": body.kcal,
        "proteinGrams": body.proteinGrams,
        "timeLabel": body.timeLabel,
    }


@router.post("/nutrition/hydration")
async def add_hydration(body: HydrationAddRequest) -> dict[str, Any]:
    async with AsyncSessionLocal() as session:
        session.add(HydrationRow(delta_ml=body.deltaMl))
        await session.commit()
        total = (await session.execute(select(func.coalesce(func.sum(HydrationRow.delta_ml), 0)))).scalar_one()
    return {"addedMl": body.deltaMl, "totalDeltaMl": int(total)}


@router.post("/family/fever-triage")
async def pediatric_fever_triage(body: FeverTriageRequest) -> dict[str, Any]:
    """Deterministic, weight-based pediatric fever dosing (never LLM-generated)."""
    paracetamol_mg = round(body.weightKg * 15.0)
    ibuprofen_mg = round(body.weightKg * 10.0) if body.ageMonths >= 6 else None
    high_fever = body.temperatureC >= 39.0
    return {
        "weightKg": body.weightKg,
        "temperatureC": body.temperatureC,
        "highFeverAlert": high_fever,
        "paracetamolDoseMg": paracetamol_mg,
        "paracetamolSchedule": "Every 4–6 hours as needed (max 4 doses / 24h)",
        "ibuprofenDoseMg": ibuprofen_mg,
        "ibuprofenSchedule": "Every 6–8 hours (age >= 6 months)" if ibuprofen_mg else "Not recommended under 6 months",
        "redFlags": [
            "Difficulty breathing or fast breathing",
            "Non-blanching rash or stiff neck",
            "Inconsolable crying, lethargy, or seizures",
            "No wet diapers / tears for 8+ hours",
        ],
    }
