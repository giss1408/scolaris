from fastapi import APIRouter

from app.app_config import parse_app_config, resolve_app_config
from app.config import get_settings

router = APIRouter(prefix="/v1", tags=["app"])


@router.get("/app-config")
async def app_config(app: str = "", platform: str = "") -> dict:
    """Public: the app asks before anyone signs in. Nothing here is secret."""
    return resolve_app_config(parse_app_config(get_settings().app_config), app, platform)
