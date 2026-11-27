"""Smoke tests: the school's colour, its own pupil numbers and its days without class."""

from datetime import date, timedelta

from app.services.colors import contrast_with_white
from tests.test_api import setup_class


async def test_colour_only_readable_ones_and_only_the_director(client, school):
    d, sec = school["director"], school["secretary"]
    assert (await client.get("/v1/me", headers=d)).json()["school"]["color"] is None
    assert (await client.put("/v1/school/color", headers=sec, json={"color": "#1D4ED8"})).status_code == 403
    assert (await client.put("/v1/school/color", headers=d, json={"color": "#FFEE00"})).json()["detail"] == "color_too_light"
    assert (await client.put("/v1/school/color", headers=d, json={"color": "bleu"})).json()["detail"] == "color_format"
    assert (await client.put("/v1/school/color", headers=d, json={"color": "#1d4ed8"})).json() == {"color": "#1D4ED8"}
    assert (await client.get("/v1/me", headers=sec)).json()["school"]["color"] == "#1D4ED8"
    assert (await client.put("/v1/school/color", headers=d, json={"color": None})).json() == {"color": None}
    assert contrast_with_white("#0F766E") >= 4.5


async def test_school_chooses_pupil_numbers(client, school):
    d = school["director"]
    room = (await setup_class(client, school))["id"]

    def pupil(**more):
        return {"last_name": "Koné", "first_names": "Awa", "sex": "F", "enrollment": {"classroom_id": room}, **more}

    own = await client.post("/v1/students", headers=d, json=pupil(internal_number="elv-2026-000001"))
    assert own.status_code == 201 and own.json()["internal_number"] == "ELV-2026-000001"
    auto = await client.post("/v1/students", headers=d, json=pupil())
    assert auto.status_code == 201 and auto.json()["internal_number"] == "ELV-2026-000002"  # steps over the typed one
    taken = await client.post("/v1/students", headers=d, json=pupil(internal_number="ELV-2026-000001"))
    assert taken.status_code == 409 and taken.json()["detail"] == "student_number_taken"
    assert (await client.post("/v1/students", headers=d, json=pupil(internal_number="<x>"))).json()["detail"] == "student_number_format"
    url = f"/v1/students/{auto.json()['id']}/numbers"
    changed = await client.put(url, headers=d, json={"internal_number": "GSP/12", "matricule_mena": "20123456a"})
    assert changed.status_code == 200 and changed.json()["internal_number"] == "GSP/12" and changed.json()["matricule_mena"] == "20123456A"
    assert (await client.put(url, headers=d, json={"internal_number": "ELV-2026-000001"})).json()["detail"] == "student_number_taken"
    assert (await client.put(url, headers=d, json={"internal_number": ""})).json()["detail"] == "student_number_format"
    assert (await client.put(url, headers=d, json={"matricule_mena": ""})).json()["matricule_mena"] is None
    assert (await client.put(url, headers=school["accountant"], json={"internal_number": "X1"})).status_code == 403


async def test_free_days_and_weekly_days_off(client, school):
    d, sec = school["director"], school["secretary"]
    room = (await setup_class(client, school))["id"]
    pupil = (await client.post("/v1/students", headers=d, json={"last_name": "Koné", "first_names": "Awa", "sex": "F", "enrollment": {"classroom_id": room}})).json()
    assert pupil["enrollment_id"]
    assert (await client.put("/v1/school/days-off", headers=sec, json={"days": [6]})).status_code == 403
    assert (await client.put("/v1/school/days-off", headers=d, json={"days": [1, 2, 3, 4, 5, 6]})).json()["detail"] == "no_school_day_left"
    assert (await client.put("/v1/school/days-off", headers=d, json={"days": [6, 6]})).json()["days_off"] == [6]
    subject = (await client.post("/v1/subjects", headers=d, json={"name": "Mathématiques"})).json()["id"]
    refused = await client.post(f"/v1/classrooms/{room}/timetable/slots", headers=d, json={"weekday": 6, "start": "08:00", "end": "09:00", "subject_id": subject})
    assert refused.json()["detail"] == "day_off"
    today = date.today()
    start = today + timedelta(days=1)
    made = await client.post("/v1/school/free-days", headers=d, json={"starts_on": start.isoformat(), "ends_on": (start + timedelta(days=2)).isoformat(), "label": "Congés de test"})
    assert made.status_code == 201, made.text
    again = await client.post("/v1/school/free-days", headers=d, json={"starts_on": start.isoformat(), "label": "Autre"})
    assert again.json()["detail"] == "free_days_overlap"
    assert (await client.post("/v1/school/free-days", headers=d, json={"starts_on": start.isoformat(), "ends_on": today.isoformat(), "label": "Envers"})).json()["detail"] == "end_before_start"
    week = (await client.get(f"/v1/classrooms/{room}/timetable", headers=sec)).json()
    assert week["days_off"] == [6] and [f["label"] for f in week["free_days"]] == ["Congés de test"]
    free = start if start.isoweekday() != 7 else start + timedelta(days=1)
    slot = await client.post(f"/v1/classrooms/{room}/timetable/slots", headers=d, json={"weekday": free.isoweekday(), "start": "08:00", "end": "09:00", "subject_id": subject}) if free.isoweekday() != 6 else None
    if slot is not None:
        cancel = await client.post(f"/v1/timetable/slots/{slot.json()['id']}/cancellations", headers=d, json={"on_date": free.isoformat(), "reason": "formation"})
        assert cancel.json()["detail"] == "no_school_that_day" and "Congés de test" in cancel.json()["message"]
    assert (await client.delete(f"/v1/school/free-days/{made.json()['id']}", headers=sec)).status_code == 403
    assert (await client.delete(f"/v1/school/free-days/{made.json()['id']}", headers=d)).status_code == 200
    assert (await client.get("/v1/school/calendar", headers=sec)).json() == {"days_off": [6], "free_days": []}
