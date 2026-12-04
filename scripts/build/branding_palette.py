#!/usr/bin/env python3
"""Read colour tokens from branding/colours/palette.json."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path


def load_palette(path: Path) -> dict[str, str]:
    try:
        palette = json.loads(path.read_text())
    except OSError as error:
        raise SystemExit(f"cannot read branding palette {path}: {error}") from error
    except json.JSONDecodeError as error:
        raise SystemExit(f"invalid branding palette {path}: {error}") from error

    entries = palette.get("colours") if isinstance(palette, dict) else None
    if not isinstance(entries, list):
        raise SystemExit(f"branding palette {path} has no colours list")

    colours: dict[str, str] = {}
    for entry in entries:
        if not isinstance(entry, dict):
            raise SystemExit(f"invalid colour entry in {path}")
        token = entry.get("token")
        value = entry.get("hex")
        if not isinstance(token, str) or not token:
            raise SystemExit(f"colour entry in {path} has no token")
        if not isinstance(value, str) or not re.fullmatch(
            r"#[0-9A-Fa-f]{6}", value
        ):
            raise SystemExit(
                f"colour token {token!r} in {path} needs a six-digit hex value"
            )
        if token in colours:
            raise SystemExit(f"duplicate colour token {token!r} in {path}")
        colours[token] = value
    return colours


def main() -> int:
    default_palette = (
        Path(__file__).resolve().parents[2]
        / "branding"
        / "colours"
        / "palette.json"
    )
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("token", help="palette token to print")
    parser.add_argument("--file", type=Path, default=default_palette)
    arguments = parser.parse_args()

    colours = load_palette(arguments.file)
    if arguments.token not in colours:
        parser.error(f"unknown colour token: {arguments.token}")
    print(colours[arguments.token])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
