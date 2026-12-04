"""Opening a school: its record, its current year and its first director. Used by the team's screen and by the command line."""

from regisse_kit.phone import InvalidPhone, normalize_ci_phone
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.errors import BadRequest
from app.models import AcademicYear, AuditLog, School, StaffMember
from app.schemas import SchoolIn
from app.services import auth_client


async def create_school(db: AsyncSession, data: SchoolIn, *, by: str) -> School:
    """Everything is checked BEFORE the director is enrolled at auth: an account made for a school that is then refused would keep her
    number taken. Adds to the session and flushes; the caller commits."""
    if data.ends_on <= data.starts_on:
        raise BadRequest("dates_invalid", "La fin de l'année doit être après la rentrée.")
    try:
        phone = normalize_ci_phone(data.director_phone, allow_test_numbers=get_settings().test_numbers)
    except InvalidPhone as e:
        raise BadRequest("phone_invalid", str(e)) from None
    uid = await auth_client.enrol_staff(phone=phone, display_name=data.director_name, role="director")
    school = School(name=data.name, kind=data.kind, city=data.city or None, code_mena=data.code_mena or None, phone=data.phone or None)
    db.add(school)
    await db.flush()
    db.add(StaffMember(school_id=school.id, auth_user_id=uid, display_name=data.director_name, role="director"))
    db.add(AcademicYear(school_id=school.id, label=data.year, starts_on=data.starts_on, ends_on=data.ends_on, is_current=True))
    db.add(AuditLog(school_id=school.id, action="school.created", entity="school", detail={"by": by}))
    return school
