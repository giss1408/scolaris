"""Platform-team commands. The first director of a school is created here (not through the API): the platform team enrols her at auth,
then sends her the WhatsApp activation code (team space, "Codes à envoyer"). The team's "Nouvelle école" screen does the same.

    python -m app.cli create-school --name "Groupe Scolaire Les Palmiers" --city Abidjan --kind prive_laic \
        --director-name "Awa Koné" --director-phone 0701020304 --year 2026-2027 --starts 2026-09-14 --ends 2027-06-30
"""

import argparse
import asyncio

from app.db import SessionLocal
from app.schemas import SchoolIn
from app.services import schools


async def create_school(a: argparse.Namespace) -> None:
    data = SchoolIn(name=a.name, kind=a.kind, city=a.city, code_mena=a.code_mena, phone=a.phone, director_name=a.director_name,
                    director_phone=a.director_phone, year=a.year, starts_on=a.starts, ends_on=a.ends)
    async with SessionLocal() as db:
        school = await schools.create_school(db, data, by="cli")
        await db.commit()
        print(f"School {school.id} created. Director enrolled at auth: send her the WhatsApp activation code (team space, Codes à envoyer).")


def main() -> None:
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("create-school")
    c.add_argument("--name", required=True)
    c.add_argument("--city")
    c.add_argument("--code-mena")
    c.add_argument("--phone", help="economat line quoted in reminders")
    c.add_argument("--kind", choices=["public", "prive_laic", "prive_confessionnel"], default="prive_laic")
    c.add_argument("--director-name", required=True)
    c.add_argument("--director-phone", required=True)
    c.add_argument("--year", required=True)
    c.add_argument("--starts", required=True)
    c.add_argument("--ends", required=True)
    args = p.parse_args()
    asyncio.run(create_school(args))


if __name__ == "__main__":
    main()
