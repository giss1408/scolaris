"""The days a school does not work: its weekly days off, and the dated free days the director enters. Sunday is never a school day."""

from datetime import date, timedelta

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app import clock
from app.errors import BadRequest
from app.models import FreeDay, School

WEEKDAYS = ("lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche")


def free_day_json(f: FreeDay) -> dict:
    return {"id": f.id, "starts_on": f.starts_on.isoformat(), "ends_on": f.ends_on.isoformat(), "label": f.label}


async def calendar_of(db: AsyncSession, school_id: int) -> dict:
    """What the screens need: weekly days off, and the free days that are not long past."""
    school = await db.get(School, school_id)
    since = clock.now().date() - timedelta(days=31)
    rows = await db.scalars(select(FreeDay).where(FreeDay.school_id == school_id, FreeDay.ends_on >= since).order_by(FreeDay.starts_on, FreeDay.id))
    return {"days_off": list(school.days_off or []), "free_days": [free_day_json(f) for f in rows]}


async def closed_reason(db: AsyncSession, school_id: int, day: date) -> str | None:
    """Why there is no class that day, or None when the school works."""
    if day.isoweekday() == 7:
        return "dimanche"
    label = await db.scalar(select(FreeDay.label).where(FreeDay.school_id == school_id, FreeDay.starts_on <= day, FreeDay.ends_on >= day).limit(1))
    if label:
        return label
    school = await db.get(School, school_id)
    if day.isoweekday() in (school.days_off or []):
        return f"le {WEEKDAYS[day.isoweekday() - 1]} n'est pas un jour de classe"
    return None


async def require_school_day(db: AsyncSession, school_id: int, day: date) -> None:
    reason = await closed_reason(db, school_id, day)
    if reason:
        raise BadRequest("no_school_that_day", f"Pas de classe le {day.strftime('%d/%m')} : {reason}.")
