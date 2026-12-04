from datetime import date, time
from decimal import Decimal
from typing import Annotated, Literal

from pydantic import BaseModel, Field, StringConstraints, field_validator

from app.levels import ALL_LEVELS, CANCEL_REASONS, DISCOUNT_KINDS, EVAL_TYPES, FEE_KINDS, PAYMENT_METHODS

Level = Literal[tuple(ALL_LEVELS)]  # type: ignore[valid-type]
FeeKind = Literal[tuple(FEE_KINDS)]  # type: ignore[valid-type]
Method = Literal[tuple(PAYMENT_METHODS)]  # type: ignore[valid-type]
DiscountKind = Literal[tuple(DISCOUNT_KINDS)]  # type: ignore[valid-type]


Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=2, max_length=80)]


def _short(n: int):
    return Annotated[str, StringConstraints(strip_whitespace=True, max_length=n)] | None


class SchoolIn(BaseModel):
    name: Annotated[str, StringConstraints(strip_whitespace=True, min_length=2, max_length=160)]
    kind: Literal["public", "prive_laic", "prive_confessionnel"] = "prive_laic"
    city: _short(80) = None
    code_mena: _short(40) = None
    phone: _short(20) = None  # the economat line quoted in reminders
    director_name: Name
    director_phone: Annotated[str, StringConstraints(strip_whitespace=True, min_length=6, max_length=32)]
    year: str = Field(pattern=r"^\d{4}-\d{4}$")
    starts_on: date
    ends_on: date


class YearIn(BaseModel):
    label: str = Field(pattern=r"^\d{4}-\d{4}$")
    starts_on: date
    ends_on: date
    is_current: bool = True


class ClassroomIn(BaseModel):
    year_id: int
    level: Level
    series: str | None = Field(default=None, max_length=4)
    name: str = Field(min_length=1, max_length=40)
    capacity: int | None = Field(default=None, ge=1, le=200)


class ContactIn(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    relation: Literal["pere", "mere", "tuteur", "autre"] = "autre"
    phone: str
    preferred_channel: Literal["whatsapp", "sms", "appel"] = "whatsapp"
    whatsapp_optin: bool = False
    financial_responsible: bool = False


class EnrollIn(BaseModel):
    classroom_id: int
    options: list[FeeKind] = []


class StudentIn(BaseModel):
    last_name: str = Field(min_length=1, max_length=80)
    first_names: str = Field(min_length=1, max_length=120)
    sex: Literal["M", "F"]
    birth_date: date | None = None
    birth_place: str | None = Field(default=None, max_length=80)
    matricule_mena: str | None = Field(default=None, max_length=20)
    internal_number: str | None = Field(default=None, max_length=20)  # the school's own number; blank: numbered automatically
    assigned: bool = False
    family_id: int | None = None  # join an existing family (siblings); otherwise a new one is created
    contacts: list[ContactIn] = []
    enrollment: EnrollIn

    @field_validator("matricule_mena", "internal_number")
    @classmethod
    def _blank(cls, v: str | None) -> str | None:
        return (v or "").strip().upper() or None


class StudentNumbersIn(BaseModel):
    """Only the fields sent are changed. The school's number cannot be removed; the national matricule can."""

    internal_number: str | None = Field(default=None, max_length=20)
    matricule_mena: str | None = Field(default=None, max_length=20)

    @field_validator("internal_number", "matricule_mena")
    @classmethod
    def _blank(cls, v: str | None) -> str | None:
        return (v or "").strip().upper() or None


class DaysOffIn(BaseModel):
    days: list[int] = Field(max_length=6)  # 1 = Monday ... 6 = Saturday (Sunday is always without class)

    @field_validator("days")
    @classmethod
    def _weekdays(cls, v: list[int]) -> list[int]:
        if any(d < 1 or d > 6 for d in v):
            raise ValueError("weekday out of range")
        return sorted(set(v))


class FreeDayIn(BaseModel):
    starts_on: date
    ends_on: date | None = None  # none: that one day
    label: str = Field(min_length=2, max_length=80)


class SchoolColorIn(BaseModel):
    color: str | None = Field(default=None, max_length=7)  # null: back to Scolaris's colour


class FeeLineIn(BaseModel):
    kind: FeeKind
    label: str = Field(min_length=1, max_length=80)
    amount: int = Field(gt=0, le=100_000_000)
    due_date: date
    optional: bool = False
    applies_to: Literal["all", "assigned", "non_assigned"] = "all"


class FeeScheduleIn(BaseModel):
    """Replaces the whole schedule of one level for one year (what the school really edits: the list of lines)."""

    year_id: int
    level: Level
    lines: list[FeeLineIn]


class PaymentIn(BaseModel):
    amount: int = Field(gt=0, le=100_000_000)
    method: Method
    reference: str | None = Field(default=None, max_length=80)
    idempotency_key: str | None = Field(default=None, min_length=8, max_length=64)


class VoidIn(BaseModel):
    reason: str = Field(min_length=3, max_length=240)


class DiscountIn(BaseModel):
    kind: DiscountKind
    amount: int = Field(gt=0, le=100_000_000)
    reason: str = Field(min_length=3, max_length=240)


class StaffIn(BaseModel):
    display_name: str = Field(min_length=2, max_length=120)
    phone: str
    role: Literal["accountant", "secretary", "teacher"]  # the director is created by the platform team, not by herself


class SubjectIn(BaseModel):
    name: str = Field(min_length=2, max_length=60)


class CoefLine(BaseModel):
    subject_id: int
    coef: int = Field(ge=0, le=20)


class CoefficientsIn(BaseModel):
    year_id: int
    level: Level
    lines: list[CoefLine]


class EvaluationIn(BaseModel):
    classroom_id: int
    subject_id: int
    period: int = Field(ge=1, le=3)
    kind: Literal[tuple(EVAL_TYPES)]  # type: ignore[valid-type]
    title: str | None = Field(default=None, max_length=80)
    held_on: date | None = None
    max_score: Literal[10, 20] = 20


class GradeIn(BaseModel):
    enrollment_id: int
    value: Decimal | None = Field(default=None, ge=0, max_digits=5, decimal_places=2)
    absent: bool = False


class GradesIn(BaseModel):
    grades: list[GradeIn]


class RemarkIn(BaseModel):
    period: int = Field(ge=1, le=3)
    conduct: Decimal | None = Field(default=None, ge=0, le=20, max_digits=4, decimal_places=2)
    appreciation: str | None = Field(default=None, max_length=240)
    sanction: Literal["avertissement_travail", "avertissement_conduite", "blame"] | None = None
    decision: Literal["passage", "redoublement", "exclusion", "reorientation"] | None = None


class TeacherAssignmentIn(BaseModel):
    staff_id: int
    subject_id: int | None = None  # None: all the subjects she gives in this class


class ClassTeachersIn(BaseModel):
    head_teacher_id: int | None = None
    assignments: list[TeacherAssignmentIn] = []


class AbsenceIn(BaseModel):
    enrollment_id: int
    kind: Literal["absence", "retard"] = "absence"
    slot: Literal["matin", "soir", "jour"] = "jour"
    justified: bool = False
    reason: str | None = Field(default=None, max_length=160)


class AbsencesIn(BaseModel):
    day: date
    entries: list[AbsenceIn]
    # true: the list is the COMPLETE roll call of that day for these slots, so entries removed from the list are un-recorded
    replace: bool = False
    classroom_id: int | None = None


class SlotIn(BaseModel):
    weekday: int = Field(ge=1, le=6)  # 1 = Monday ... 6 = Saturday
    start: time
    end: time
    subject_id: int
    teacher_id: int | None = None
    room: str | None = Field(default=None, max_length=30)


class SubstituteIn(BaseModel):
    staff_id: int | None = None  # None: no replacement


class CancelIn(BaseModel):
    on_date: date
    substitute_staff_id: int | None = None  # director / secretary only
    reason: Literal[tuple(CANCEL_REASONS)]  # type: ignore[valid-type]
    note: str | None = Field(default=None, max_length=160)


class RollEntryIn(BaseModel):
    enrollment_id: int
    kind: Literal["absence", "retard"] = "absence"
    justified: bool = False
    reason: str | None = Field(default=None, max_length=160)


class CourseRollIn(BaseModel):
    on_date: date
    entries: list[RollEntryIn]  # the pupils NOT present; everyone else in the class is present


class AbsenceReportIn(BaseModel):
    day: date
    reason: Literal["maladie", "rendez_vous", "famille", "autre"]
    note: str | None = Field(default=None, max_length=160)
