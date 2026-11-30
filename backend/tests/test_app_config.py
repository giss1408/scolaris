"""What the installed app asks at startup (platform/docs/app-config.md)."""

import json

import pytest
from httpx import ASGITransport, AsyncClient

from app.app_config import parse_app_config, resolve_app_config
from app.config import Settings, get_settings
from app.main import app

NOTHING = {"min_build": 0, "update_url": None, "features": {}}
RAW = json.dumps({
    "scolaris": {
        "features": {"messages": False},
        "android": {"min_build": 7, "update_url": "https://example.com/get"},
    }
})


def test_empty_blocks_nothing_and_hides_nothing():
    assert resolve_app_config(parse_app_config("  "), "scolaris", "android") == NOTHING


def test_configured_app_and_platform():
    assert resolve_app_config(parse_app_config(RAW), "scolaris", "android") == {
        "min_build": 7,
        "update_url": "https://example.com/get",
        "features": {"messages": False},
    }


@pytest.mark.parametrize("app_id, platform", [("other", "android"), ("", "ios")])
def test_unknown_app_gets_the_defaults(app_id, platform):
    assert resolve_app_config(parse_app_config(RAW), app_id, platform) == NOTHING


@pytest.mark.parametrize("platform", ["ios", "web", "features", ""])
def test_switches_apply_without_a_platform_block(platform):
    assert resolve_app_config(parse_app_config(RAW), "scolaris", platform) == {**NOTHING, "features": {"messages": False}}


@pytest.mark.parametrize(
    "raw",
    [
        "{not json",
        "[]",
        '{"scolaris": 1}',
        '{"scolaris": {"andriod": {}}}',
        '{"scolaris": {"android": {"minbuild": 2}}}',
        '{"scolaris": {"android": {"min_build": "2"}}}',
        '{"scolaris": {"android": {"min_build": -1}}}',
        '{"scolaris": {"android": {"min_build": true}}}',
        '{"scolaris": {"android": {"update_url": "http://example.com"}}}',
        '{"scolaris": {"features": {"messages": "off"}}}',
        '{"scolaris": {"features": []}}',
    ],
)
def test_a_mistake_is_refused(raw):
    with pytest.raises(ValueError):
        parse_app_config(raw)


def test_a_mistake_stops_the_start(monkeypatch):
    monkeypatch.setenv("SCO_APP_CONFIG", "{not json")
    with pytest.raises(ValueError, match="app config"):
        Settings()


async def test_endpoint_needs_no_sign_in(monkeypatch):
    monkeypatch.setattr(get_settings(), "app_config", RAW)
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        res = await client.get("/v1/app-config", params={"app": "scolaris", "platform": "android"}, headers={"Authorization": "Bearer stale"})
        bare = await client.get("/v1/app-config")
    assert res.status_code == 200
    assert res.json() == {"min_build": 7, "update_url": "https://example.com/get", "features": {"messages": False}}
    assert bare.json() == NOTHING
