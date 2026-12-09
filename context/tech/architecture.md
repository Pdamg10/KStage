# Architecture — Widget

## Target Platform
- **OS & Shell:** CachyOS Linux · KDE Plasma 6.8.2 · Wayland
- **UI Framework:** Qt 6.12 QML + KDE Kirigami + Plasma 6 Applet API (`org.kde.plasma.plasmoid`)
- **System Telemetry:** `org.kde.ksysguard.sensors` (`libksysguard` + `ksystemstats` already installed) + battery status via KDE power/UPower sensors
- **Music Player Bridge:** Native KDE `org.kde.plasma.private.mpris` (`libkmprisplugin.so` verified installed) targeting Pham's `org.mpris.MediaPlayer2.CustomMusicPlayer` (event-driven D-Bus, ~0 overhead)
- **Media Playback:** Qt Quick `Image` / `AnimatedImage` + `QtMultimedia` (`qt6-multimedia 6.12.0` already installed)
- **Public Portability:** Zero `QtWebEngine` dependency and zero personal filesystem paths so KStage runs smoothly on any standard KDE Plasma 6 installation.

## High-Level Component Architecture

```text
Widget (PlasmoidItem — NoBackground desktop stage)
├── Config Bridge (Plasmoid.configuration via KConfig XML)
├── CoreClock (Time, day, date — 1s or 60s timer depending on showSeconds)
├── HealthEngine (KSysGuard SensorDataModel / Sensor — slow 5-10s poll + threshold state)
│   └── HealthPill / Toast (hidden by default; shows on hover, periodic peek, or warning)
├── MusicBridge (org.kde.plasma.private.mpris — event-driven D-Bus prioritizing CustomMusicPlayer)
│   └── MiniMusicBar (auto-hides when stopped; cover, title/artist, prev/play-pause/next, Raise())
└── StageLoader (QML Loader — instantiates ONLY the active mode)
    ├── PetStage.qml    (Drag + FrameAnimation gravity/bounce + 22 pixel-art pets + 18 facial expressions + health/music reactions)
    └── MediaStage.qml  (Image / AnimatedImage / MediaPlayer+VideoOutput + play/pause & switcher)
```

## Resource & Performance Invariants (Low RAM / CPU / GPU)
1. **Single-Process Reuse:** Running as a native KDE Plasma 6 Plasmoid reuses `plasmashell`'s Qt6/QML scene graph instead of spawning a separate Electron or Python GUI runtime.
2. **True Lazy Unloading (`Loader`):**
   - `StageLoader` sets `active: mode !== "none"` and swaps `sourceComponent`/`source` cleanly so inactive modules consume **0 MB**.
   - **Critical WebEngine trade-off:** `QtWebEngine` spawns a Chromium renderer process (~100–200 MB RAM) *only while `mode === "love"` is active*. Switching back to `pet`, `media`, or `none` destroys the `WebEngineView` and releases that memory.
3. **Idle = 0 FPS Computation:**
   - `PetStage` physics (`FrameAnimation` for gravity, velocity, bounce) runs **only while dragged/falling/animating** (`running: isFalling || isBouncing`) and stops completely once grounded.
   - `CoreClock` uses a 60-second aligned timer when seconds are hidden.
   - `HealthEngine` polls gently (5–10 s) using native KSysGuard sensors (never spawning subprocess shell commands like `top`/`free`).
   - `MediaStage` and `LoveStage` expose one-click pause and optional auto-pause when on battery.
4. **Wayland Safety:**
   - The widget operates cleanly inside its resizable transparent desktop bounding box (`Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground`).
   - No X11 global window-positioning hacks required.

## Product Scope Note (Public Distribution)
- The earlier personal `Love` HTML5 stage was intentionally removed so KStage stays ultra-lightweight (zero `QtWebEngine` dependency) and universally usable for anyone installing it on KDE Plasma 6. Users who want animated scenes or loops can load any local GIF/WebP/MP4/WebM directly in `MediaStage`.

## Planned Directory Layout (Phases 1–5)
```text
Widget/
├── metadata.json                   # Plasma 6 Plasmoid manifest (Phase 1)
├── contents/
│   ├── config/
│   │   ├── main.xml                # Persistent KConfig schema
│   │   └── config.qml              # Settings tabs registry
│   └── ui/
│       ├── main.qml                # Root PlasmoidItem + layout + StageLoader
│       ├── components/             # CoreClock, HealthEngine, HealthOverlay, StageControls
│       ├── stages/                 # PetStage, MediaStage, LoveStage
│       └── config/                 # configGeneral, configHealth, configStage
├── assets/                         # Built-in default pet sprite pack / icons
├── AGENTS.md                       # AIEF L3 root guide
├── context/                        # Project memory
├── workflow/                       # Phase pipeline
├── docs/standards/                 # AIEF specs & patterns
└── scripts/aief.py                 # AIEF L3 validator
```

## Key Technical Risks & Mitigations
- **Risk:** `plasmashell` crash or freeze from malformed QML during development.
  - **Mitigation:** Always test first in `plasmoidviewer -a .` (after installing `plasma-sdk`).
- **Risk:** High GPU usage if a heavy video or WebEngine Canvas runs continuously on battery.
  - **Mitigation:** One-click pause pill on hover + configurable auto-pause on battery + instant mode unload via `Loader`.
- **Risk:** Sensor IDs varying slightly by laptop hardware (e.g., AMD vs Intel thermal sensors in `ksystemstats`).
  - **Mitigation:** Detect available thermal/battery sensor IDs on Pham's laptop during Phase 2 and allow selecting/overriding sensor IDs in settings.
