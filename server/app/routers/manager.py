"""Manager BFF: Habits, Nutrition/Hydration, Sleep summary, and deterministic Pediatric Fever Triage."""
from __future__ import annotations

import time
from typing import Any

from fastapi import APIRouter
from pydantic import BaseModel

router = APIRouter(prefix="/manager", tags=["Manager"])

_HABITS: list[dict[str, Any]] = []
_MEALS: list[dict[str, Any]] = []
_HYDRATION_DELTA_ML: int = 0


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
    return {"habits": _HABITS}


@router.post("/habits")
async def add_habit(body: HabitCreateRequest) -> dict[str, Any]:
    habit = {
        "id": f"hab_{int(time.time() * 1000)}",
        "title": body.title.strip(),
        "timeLabel": body.timeLabel,
        "category": body.category,
        "completed": False,
    }
    _HABITS.append(habit)
    return habit


@router.post("/habits/{habit_id}/toggle")
async def toggle_habit(habit_id: str, completed: bool = True) -> dict[str, Any]:
    for h in _HABITS:
        if h["id"] == habit_id:
            h["completed"] = completed
            return h
    return {"id": habit_id, "completed": completed}


@router.post("/nutrition/meals")
async def log_meal(body: MealCreateRequest) -> dict[str, Any]:
    meal = {
        "id": f"meal_{int(time.time() * 1000)}",
        "name": body.name.strip(),
        "kcal": body.kcal,
        "proteinGrams": body.proteinGrams,
        "timeLabel": body.timeLabel,
    }
    _MEALS.insert(0, meal)
    return meal


@router.post("/nutrition/hydration")
async def add_hydration(body: HydrationAddRequest) -> dict[str, Any]:
    global _HYDRATION_DELTA_ML
    _HYDRATION_DELTA_ML += body.deltaMl
    return {"addedMl": body.deltaMl, "totalDeltaMl": _HYDRATION_DELTA_ML}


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
