"""Zero-duplication loader for KStage's 44-character pixel-art catalog (pixelPets.js)."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any

_CATALOG_CACHE: list[dict[str, Any]] | None = None


def _resolve_pixel_pets_js() -> Path:
    candidates: list[Path] = []
    if getattr(sys, "frozen", False) and hasattr(sys, "_MEIPASS"):
        meipass = Path(getattr(sys, "_MEIPASS"))
        candidates.append(meipass / "pixelPets.js")
        candidates.append(meipass / "contents" / "ui" / "stages" / "pixelPets.js")
    here = Path(__file__).resolve().parent
    candidates.append(here.parent / "contents" / "ui" / "stages" / "pixelPets.js")
    candidates.append(here / "pixelPets.js")
    for p in candidates:
        if p.is_file():
            return p
    raise FileNotFoundError("Could not locate pixelPets.js catalog.")


def _js_array_to_json(js_source: str) -> list[dict[str, Any]]:
    # Strip /* ... */ and // comments
    no_block = re.sub(r"/\*.*?\*/", "", js_source, flags=re.S)
    no_line = re.sub(r"//[^\n]*", "", no_block)

    start_match = re.search(r"var\s+PET_CATALOG\s*=\s*\[", no_line)
    if not start_match:
        raise ValueError("PET_CATALOG not found in pixelPets.js")

    idx = start_match.end() - 1
    depth = 0
    in_str = False
    escape = False
    end_idx = -1
    for i in range(idx, len(no_line)):
        ch = no_line[i]
        if in_str:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == "[":
                depth += 1
            elif ch == "]":
                depth -= 1
                if depth == 0:
                    end_idx = i + 1
                    break

    if end_idx == -1:
        raise ValueError("Unterminated PET_CATALOG array in pixelPets.js")

    raw_array = no_line[idx:end_idx]
    # Quote unquoted JS object keys (id, name, category, palette, eyes, blush, grid)
    quoted = re.sub(r'([{\[,]\s*)([A-Za-z_][A-Za-z0-9_]*)(\s*:)', r'\1"\2"\3', raw_array)
    # Remove any trailing commas before } or ]
    cleaned = re.sub(r",\s*([}\]])", r"\1", quoted)
    return json.loads(cleaned)


def get_pet_catalog() -> list[dict[str, Any]]:
    global _CATALOG_CACHE
    if _CATALOG_CACHE is None:
        src = _resolve_pixel_pets_js().read_text(encoding="utf-8")
        _CATALOG_CACHE = _js_array_to_json(src)
    return _CATALOG_CACHE


def get_pet_by_id(pet_id: str) -> dict[str, Any]:
    cat = get_pet_catalog()
    for pet in cat:
        if pet["id"] == pet_id:
            return pet
    return cat[0]


def list_categories() -> list[tuple[str, str]]:
    seen: set[str] = set()
    out: list[tuple[str, str]] = [("Todas las categorías", "all")]
    for pet in get_pet_catalog():
        c = pet.get("category", "Otros")
        if c not in seen:
            seen.add(c)
            out.append((c, c))
    return out


def list_pet_options(category_filter: str = "all") -> list[tuple[str, str]]:
    filt = category_filter or "all"
    out: list[tuple[str, str]] = []
    if filt == "all":
        out.append(("☁️ Kumo (Nube nativa)", "kumo"))
    icon_map = {
        "Animales": "🐾",
        "Anime": "✨",
        "Fantasía": "🔮",
        "Gaming": "🎮",
        "Cine y Series": "🎬",
    }
    for pet in get_pet_catalog():
        c = pet.get("category", "Otros")
        if filt != "all" and c != filt:
            continue
        icon = icon_map.get(c, "🐾")
        out.append((f"{icon} {pet['name']} ({c} · Pixel Art)", pet["id"]))
    if filt == "all":
        out.append(("🖼️ Imagen o GIF personalizado", "custom"))
    return out
