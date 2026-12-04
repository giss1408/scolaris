"""What a new school still has to do (the director's "Premiers pas" card)."""

from tests.conftest import make_school, make_staff
from tests.test_api import student

URL = "/v1/setup-status"
NOTHING = {"classes": False, "fees": False, "students": False, "team": False, "subjects": False, "whatsapp": False}


async def test_each_step_is_ticked_from_what_the_school_has_really_done(client):
    sid, year = await make_school("Neuve")
    d, _ = await make_staff(sid, "director", "Directrice")
    assert (await client.get(URL, headers=d)).json() == NOTHING

    room = (await client.post("/v1/classrooms", json={"year_id": year, "level": "6e", "name": "6e 1"}, headers=d)).json()
    assert (await client.get(URL, headers=d)).json() == {**NOTHING, "classes": True}
    fee = {"kind": "scolarite", "label": "1re tranche", "amount": 50000, "due_date": "2026-10-05"}
    await client.put("/v1/fees", json={"year_id": year, "level": "5e", "lines": [fee]}, headers=d)
    assert (await client.get(URL, headers=d)).json()["fees"] is False  # fees of a level with no class bill nobody
    await client.put("/v1/fees", json={"year_id": year, "level": "6e", "lines": [fee]}, headers=d)
    assert (await client.post("/v1/students", json=student(room, contacts=[]), headers=d)).status_code == 201
    await make_staff(sid, "teacher", "Prof")
    await client.post("/v1/subjects", json={"name": "Mathématiques"}, headers=d)
    assert (await client.put("/v1/school/settings", json={"whatsapp_phone": "0701020304"}, headers=d)).status_code == 200
    assert (await client.get(URL, headers=d)).json() == {k: True for k in NOTHING}


async def test_only_the_director_of_the_school_reads_it_and_another_school_does_not_count(client, school):
    other, _ = await make_school("Autre")
    d, _ = await make_staff(other, "director", "Autre directrice")
    assert (await client.get(URL, headers=d)).json() == NOTHING  # the fixture's school has a team; this one does not see it
    for role in ("accountant", "secretary", "teacher"):
        assert (await client.get(URL, headers=school[role])).status_code == 403
