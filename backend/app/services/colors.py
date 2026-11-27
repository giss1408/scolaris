"""The colour a school gives the app: white text sits on it, so it must be dark enough to read."""

import re

from app.errors import BadRequest

MIN_CONTRAST = 4.5  # WCAG AA for normal text


def contrast_with_white(color: str) -> float:
    def channel(i: int) -> float:
        c = int(color[i : i + 2], 16) / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    luminance = 0.2126 * channel(1) + 0.7152 * channel(3) + 0.0722 * channel(5)
    return 1.05 / (luminance + 0.05)


def school_color(raw: str) -> str:
    color = raw.strip().upper()
    if not re.fullmatch(r"#[0-9A-F]{6}", color):
        raise BadRequest("color_format", "Écrivez la couleur sous la forme #1D4ED8.")
    if contrast_with_white(color) < MIN_CONTRAST:
        raise BadRequest("color_too_light", "Cette couleur est trop claire : le texte blanc ne serait pas lisible.")
    return color
