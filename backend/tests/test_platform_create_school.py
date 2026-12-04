"""The Scolaris team creates a school and its first director from the app."""

import argparse
import time

import pytest
from sqlalchemy import func, select

from app import cli
from app.db import SessionLocal
from app.errors import Conflict
from app.models import AcademicYear, AuditLog, PlatformAudit, School, StaffMember
from app.services import auth_client
from tests.test_platform import admin

URL = "/v1/platform/schools"


def body(**kw) -> dict:
    return {"name": "Groupe Scolaire Les Palmiers", "city": "Abidjan", "kind": "prive_laic", "director_name": "Awa Koné", "director_phone": "07 01 02 03 04",
            "year": "2026-2027", "starts_on": "2026-09-14", "ends_on": "2027-06-30", **kw}


async def count(model) -> int:
    async with SessionLocal() as db:
        return int(await db.scalar(select(func.count()).select_from(model)))


async def test_creating_a_school_enrols_its_director_and_opens_its_year(client):
    r = await client.post(URL, json=body(code_mena=" 012345 ", phone="27 22 00 00 00"), headers=admin())
    assert r.status_code == 201, r.text
    assert pytest.auth_calls["enrolled"] == [("+2250701020304", "Awa Koné", "director")]
    async with SessionLocal() as db:
        s = await db.get(School, r.json()["id"])
        assert (s.name, s.city, s.kind, s.code_mena, s.phone, s.status) == ("Groupe Scolaire Les Palmiers", "Abidjan", "prive_laic", "012345", "27 22 00 00 00", "active")
        d = (await db.scalars(select(StaffMember).where(StaffMember.school_id == s.id))).one()
        assert (d.display_name, d.role, d.active) == ("Awa Koné", "director", True)
        y = (await db.scalars(select(AcademicYear).where(AcademicYear.school_id == s.id))).one()
        assert (y.label, y.is_current) == ("2026-2027", True)
        assert (await db.scalars(select(AuditLog.action).where(AuditLog.school_id == s.id))).all() == ["school.created"]
        assert (await db.scalars(select(PlatformAudit.action).where(PlatformAudit.school_id == s.id))).all() == ["school.created"]
    assert [x["name"] for x in (await client.get(URL, headers=admin())).json()] == ["Groupe Scolaire Les Palmiers"]


async def test_only_a_team_member_with_a_fresh_password_creates_a_school(client, school):
    before = await count(School)
    assert (await client.post(URL, json=body(), headers=school["director"])).status_code == 403
    assert (await client.post(URL, json=body(), headers=admin(auth_time=time.time() - 3600))).json()["detail"] == "step_up_required"
    pytest.auth_calls["session_alive"] = False
    assert (await client.post(URL, json=body(), headers=admin())).json()["detail"] == "session_ended"
    assert await count(School) == before and pytest.auth_calls["enrolled"] == []


async def test_a_mistake_is_refused_before_any_account_is_created(client):
    """An account created for a school that is then refused would keep the director's number taken for good."""
    for bad in ({"director_phone": "123"}, {"ends_on": "2026-09-14"}, {"ends_on": "2026-01-01"}, {"year": "2026"}, {"starts_on": "14/09/2026"},
                {"name": "   "}, {"director_name": " "}, {"kind": "autre"}):
        r = await client.post(URL, json=body(**bad), headers=admin())
        assert r.status_code in (400, 422), (bad, r.text)
    assert pytest.auth_calls["enrolled"] == [] and await count(School) == 0


async def test_a_number_already_in_use_creates_no_school(client, monkeypatch):
    async def taken(**kw):
        raise Conflict("phone_taken")

    monkeypatch.setattr(auth_client, "enrol_staff", taken)
    r = await client.post(URL, json=body(), headers=admin())
    assert (r.status_code, r.json()["detail"]) == (409, "phone_taken")
    assert await count(School) == 0


async def test_the_command_line_goes_through_the_same_checks(client):
    a = argparse.Namespace(name="Ecole CLI", kind="prive_laic", city=None, code_mena=None, phone=None, director_name="Awa Koné",
                           director_phone="0701020304", year="2026-2027", starts="2026-09-14", ends="2027-06-30")
    with pytest.raises(ValueError):
        await cli.create_school(argparse.Namespace(**{**vars(a), "starts": "14/09/2026"}))
    assert pytest.auth_calls["enrolled"] == []
    await cli.create_school(a)
    assert await count(School) == 1 and len(pytest.auth_calls["enrolled"]) == 1
