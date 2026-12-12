"""Standalone loader for KStage Windows 44-character pixel-art catalog (pets_catalog.json).

Decoupled from the KDE Plasma 6 Plasmoid (`contents/`) so changes in Linux or Windows
never collide or break each other.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

_CATALOG_CACHE: list[dict[str, Any]] | None = None


def _resolve_catalog_json() -> Path:
    candidates: list[Path] = []
    if getattr(sys, "frozen", False):
        if hasattr(sys, "_MEIPASS"):
            candidates.append(Path(getattr(sys, "_MEIPASS")) / "pets_catalog.json")
        exe_dir = Path(sys.executable).resolve().parent
        candidates.append(exe_dir / "_internal" / "pets_catalog.json")
        candidates.append(exe_dir / "pets_catalog.json")
    here = Path(__file__).resolve().parent
    candidates.append(here / "pets_catalog.json")
    for p in candidates:
        if p.is_file():
            return p
    raise FileNotFoundError("Could not locate standalone windows/pets_catalog.json catalog.")


def get_pet_catalog() -> list[dict[str, Any]]:
    global _CATALOG_CACHE
    if _CATALOG_CACHE is None:
        raw = _resolve_catalog_json().read_text(encoding="utf-8")
        data = json.loads(raw)
        if not isinstance(data, list) or not data:
            raise ValueError("Invalid or empty pets_catalog.json")
        _CATALOG_CACHE = data
    return _CATALOG_CACHE


def get_pet_by_id(pet_id: str) -> dict[str, Any]:
    cat = get_pet_catalog()
    for pet in cat:
        if pet.get("id") == pet_id:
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
