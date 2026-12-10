"""Persistent JSON configuration & Windows autostart helper for KStage."""

from __future__ import annotations

import json
import os
import sys
from pathlib import Path
from typing import Any

DEFAULT_CONFIG: dict[str, Any] = {
    # Window geometry & behavior
    "winX": -1,
    "winY": -1,
    "winWidth": 420,
    "winHeight": 400,
    "locked": False,
    "stayOnBottom": True,
    "startWithWindows": False,
    # Appearance
    "backdropStyle": "none",  # none | glass | tinted
    "backdropOpacity": 0.34,
    "cornerRadius": 22,
    "textColor": "#f8fafc",
    "dateColor": "",
    "greetingColor": "",
    "healthTextColor": "",
    "musicTextColor": "",
    "accentColor": "#c4b5fd",
    "useTextShadow": True,
    "showQuickBar": True,
    "clockPosition": "top",  # top | center | bottom
    "uiFontFamily": "",
    # Clock
    "showClock": True,
    "use24Hour": False,
    "showSeconds": False,
    "showWeekday": True,
    "showDate": True,
    "dateFormat": "d 'de' MMMM",
    "clockAlignment": "center",  # left | center | right
    "clockFontFamily": "",
    "clockFontSize": 48,
    "dateFontSize": 13,
    "fontWeight": "light",  # light | normal | demibold | bold
    "greetingText": "",
    # Health
    "healthDisplayMode": "smart",  # smart | hover | subtle | off
    "healthPollSeconds": 6,
    "healthPeekMinutes": 10,
    "healthPeekSeconds": 8,
    "showCpu": True,
    "showRam": True,
    "showTemp": True,
    "showBattery": True,
    "tempAlertThreshold": 78,
    "cpuAlertThreshold": 85,
    "ramAlertThreshold": 85,
    "batteryAlertThreshold": 20,
    # Music (Windows SMTC)
    "musicPlayerMode": "any",  # any | custom_priority | custom_only | off
    "musicPreferredPlayer": "",
    "musicVisibility": "active",  # playing | active | always
    "musicLayoutStyle": "card",  # card | pill | transparent | vinyl
    "musicSizePreset": "normal",  # compact | normal | large
    "musicPosition": "below_clock",  # below_clock | above_clock | bottom
    "musicShowAlbumArt": True,
    "musicArtShape": "rounded",  # rounded | circle | square
    "musicShowArtist": True,
    "musicShowAlbum": False,
    "musicShowControls": True,
    "musicShowProgressBar": True,
    "musicShowPlayerBadge": False,
    "musicWheelVolume": True,
    "musicMaxWidth": 340,
    "musicBgOpacity": 0.56,
    "musicCornerRadius": 14,
    "musicCardColor": "",
    "musicAccentColor": "",
    # Stage
    "stageMode": "pet",  # none | pet | media
    "petName": "Kumo",
    "petAvatarMode": "cat",
    "petCustomImage": "",
    "petSize": 96,
    "petAutoWander": True,
    "petReactToHealth": True,
    "petReactToMusic": True,
    "petShowBubbles": True,
    "petFreeRoam": True,
    "petAlwaysOnTop": True,
    "mediaSourceType": "file",  # file | folder
    "mediaFilePath": "",
    "mediaFolderPath": "",
    "mediaFitMode": "contain",  # contain | cover
    "mediaCornerRadius": 16,
    "mediaOpacity": 1.0,
    "mediaMuted": True,
    "mediaVolume": 0.5,
    "mediaPauseOnBattery": True,
}


def get_config_path() -> Path:
    if sys.platform == "win32":
        base = Path(os.environ.get("APPDATA", Path.home() / "AppData" / "Roaming"))
    else:
        base = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
    cfg_dir = base / "KStage"
    cfg_dir.mkdir(parents=True, exist_ok=True)
    return cfg_dir / "config.json"


def load_config() -> dict[str, Any]:
    cfg = dict(DEFAULT_CONFIG)
    path = get_config_path()
    if path.is_file():
        try:
            raw = json.loads(path.read_text(encoding="utf-8"))
            if isinstance(raw, dict):
                for k, v in raw.items():
                    if k in DEFAULT_CONFIG:
                        cfg[k] = v
        except Exception:
            pass
    return cfg


def save_config(cfg: dict[str, Any]) -> None:
    path = get_config_path()
    clean = {k: cfg.get(k, DEFAULT_CONFIG[k]) for k in DEFAULT_CONFIG}
    path.write_text(json.dumps(clean, indent=2, ensure_ascii=False), encoding="utf-8")


def set_windows_autostart(enabled: bool) -> bool:
    """Register or remove KStage in HKCU\\...\\Run on Windows. Safe no-op on non-Windows."""
    if sys.platform != "win32":
        return False
    try:
        import winreg  # type: ignore

        key_path = r"Software\Microsoft\Windows\CurrentVersion\Run"
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, key_path, 0, winreg.KEY_SET_VALUE) as key:
            if enabled:
                if getattr(sys, "frozen", False):
                    cmd = f'"{sys.executable}"'
                else:
                    script = Path(__file__).resolve().parent / "main.py"
                    pyw = Path(sys.executable).with_name("pythonw.exe")
                    exe = str(pyw) if pyw.exists() else sys.executable
                    cmd = f'"{exe}" "{script}"'
                winreg.SetValueEx(key, "KStage", 0, winreg.REG_SZ, cmd)
            else:
                try:
                    winreg.DeleteValue(key, "KStage")
                except FileNotFoundError:
                    pass
        return True
    except Exception:
        return False


def safe_hex(raw: str, fallback: str) -> str:
    s = (raw or "").strip()
    if len(s) in (7, 9) and s.startswith("#"):
        try:
            int(s[1:], 16)
            return s
        except ValueError:
            pass
    return fallback
