# Repository Snapshot — Widget

> Verified snapshot of workspace layout, local CachyOS / KDE Plasma 6 runtime, and commands. Keep synchronized after every structural change.

## Workspace Status
- **Path:** `/home/phame/Documentos/github/Widget`
- **Widget / Pet Identity:** **KStage** (`org.pham.widget`, v0.8.0) · Companion **Kumo** · **KDE Plasma 6 + Windows 10/11**
- **Current Phase:** Phase 8 complete — Cross-platform release! Added native lightweight **Windows 10/11 Edition (`windows/`)** in PyQt6 sharing all 44 pixel-art characters directly from `contents/ui/stages/pixelPets.js` with full feature parity (all-text colors, psutil vitals, Windows SMTC music, 1:1 pixel expressions, `Idle = 0 FPS` physics, System Tray, autostart) + automated GitHub Actions `.exe` builder (`.github/workflows/build-windows.yml`).

## Current File Inventory

### Plasma 6 Plasmoid (Phases 1–7)
- `metadata.json` — Plasma 6.0+ Applet manifest (`KStage`, ID `org.pham.widget`, v0.7.0, MIT, Desktop form factor).
- `README.md`, `LICENSE`, `CHANGELOG.md` — Public GitHub & KDE Store documentation, MIT license, and release changelog.
- `install.sh`, `scripts/build-plasmoid.sh` — 1-command local installer/upgrader and clean `.plasmoid` release builder (`dist/org.pham.widget-v0.7.0.plasmoid`).
- `contents/config/main.xml` — Persistent KConfig schema (`Appearance`, `Clock`, `Health`, `Music`, `Stage` groups).
- `contents/config/config.qml` — Native KDE settings categories (`Reloj y Fecha`, `Apariencia`, `Salud Laptop`, `Escenario y Media`, `Música`).
- `contents/ui/main.qml` — Root `PlasmoidItem` (`NoBackground`), passive `HoverHandler`, optional glass/tinted card, `CoreClock`, `HealthEngine`, `HealthStrip`, lazy `MusicBridge` + `MusicBar`, `StageQuickBar`, and lazy `Loader` stage slots (`PetStage` or `MediaStage` active only when selected).
- `contents/ui/components/CoreClock.qml` — Customizable clock/weekday/date with dual font support (`clockFontFamily` + `uiFontFamily`), minute-aligned zero-waste timer, and lightweight zero-FBO text shadow.
- `contents/ui/components/HealthEngine.qml` — Native KSysGuard sensors (`cpu/all/usage`, `memory/physical/usedPercent`, `cpu/all/averageTemperature`) + hardware-agnostic `org.kde.plasma.private.battery` (`BatteryControlModel`) exposing thresholds and reusable `moodState`.
- `contents/ui/components/HealthStrip.qml` — Unobtrusive floating pill (`smart`, `hover`, `subtle`, `off` modes) with startup + gentle periodic peek timer, hover reveal, and quiet threshold highlighting.
- `contents/ui/components/MusicBridge.qml` — Event-driven `org.kde.plasma.private.mpris` (`Mpris2Model`) controller prioritizing `org.mpris.MediaPlayer2.CustomMusicPlayer`, exposing track/artist/artUrl/isPlaying and `Raise()`.
- `contents/ui/components/MusicBar.qml` — Sleek auto-hiding mini music dock with album art, track/artist, `⏮ ⏯ ⏭` controls, and click-to-raise support.
- `contents/ui/components/PixelPetCanvas.qml` — Pure 1:1 pixel-art Canvas renderer on a single uniform `18×18` grid (`cell × cell`, zero mixels / zero sub-pixels; `16×16` pet centered at `(+1, +2)` with automatic full `'e'` eye-pixel clearing for zero ghost eyes), supporting 18 crisp retro pixel-art expressions and automatic dark/light eye-background contrast detection.
- `contents/ui/components/StageQuickBar.qml` — Discreet hover-only floating pill on the desktop for 1-click stage switching (`Reloj`, `Mascota`, `Media`) with zero layout shift and automatic KConfig persistence.
- `contents/ui/stages/MediaStage.qml` — Nested lazy-loaded Image, AnimatedImage (GIF/WebP), and QtMultimedia Video stage with `FolderListModel` switching, hover controls, mute toggle, and battery auto-pause.
- `contents/ui/stages/pixelPets.js` — Extensible data-driven pixel-art character registry (`PET_CATALOG`: 44 handcrafted 16×16 companions with real character names and 100% verified eye alignment across *Animales* [14], *Anime* [8], *Gaming* [8], *Fantasía* [8], and *Cine y Series* [6], with category filtering).
- `contents/ui/stages/PetStage.qml` — Interactive **Kumo** desktop pet (44 pixel-art companions + built-in cloud spirit + lazy custom PNG/WebP/GIF loader) with adaptive pixel-retro vs vector speech bubbles (zero clashing system emojis), compact auto-fit sizing, drag/lift/throw, `FrameAnimation` gravity/bounce physics (`Idle = 0 FPS`), full-zone autonomous roaming (distance-scaled stroll + walk bob + playful hops) + 18 facial expressions across 13 spontaneous actions & 12 poke reactions + tickle easter egg, laptop-health moods, and music-playing groove with 4 staggered floating musical notes (`♪ ♫ ♬ ♩`) that drift upward and fade out in the air.
- `contents/ui/config/configClock.qml` — Native `KCM.SimpleKCM` settings page with curated + full system font picker & live clock preview.
- `contents/ui/config/configAppearance.qml` — Native `KCM.SimpleKCM` settings page with backdrop style/opacity/radius, clock position, quick-bar toggle, secondary UI font picker, 14 curated color palettes (including dark-ink palettes for light wallpapers), 16 quick swatches, native `ColorDialog` pickers for every text layer (Clock, Date, Greeting/AM-PM, Health, Music/Bubbles, Accent), and adaptive live preview.
- `contents/ui/config/configHealth.qml` — Native `KCM.SimpleKCM` settings page for health visibility mode, metric toggles, polling/peek intervals, and warning thresholds.
- `contents/ui/config/configStage.qml` — Native `KCM.SimpleKCM` settings page for stage mode (`none`, `pet`, `media`), Kumo/pixel-art pet customization with category filter & live preview, and Media single-file/folder pickers.
- `contents/ui/config/configMusic.qml` — Native `KCM.SimpleKCM` settings page for MPRIS2 player priority, auto-visibility mode, and album cover toggle.

### Windows 10/11 Edition (`windows/` — PyQt6)
- `windows/main.py` — Frameless transparent desktop widget (`WindowStaysOnBottomHint`), System Tray, hover `StageQuickBar`, smart minute-aligned clock, quiet health pill, SMTC music bar, and lazy stage host.
- `windows/config_store.py` — Persistent JSON configuration (AppData/KStage on Windows) + Windows Startup Registry autostart toggle.
- `windows/pets_loader.py` — Zero-duplication parser loading all 44 characters directly from `contents/ui/stages/pixelPets.js`.
- `windows/pixel_pet_canvas.py` — Pure 1:1 `18×18` QPainter pixel-art renderer (18 expressions, zero mixels, zero ghost eyes) + Vector Kumo.
- `windows/pet_stage.py`, `windows/media_stage.py`, `windows/health_monitor.py`, `windows/music_bridge.py`, `windows/config_dialog.py` — Full PyQt6 parity modules + `windows/requirements.txt`, `windows/build.bat`, and `.github/workflows/build-windows.yml`.

### AIEF L3 & Tooling
- `AGENTS.md` — Root AI engineering guide and invariants.
- `scripts/aief.py` — Zero-dependency Python 3 AIEF L3 doctor & reference validator.
- `.gitignore` — Excludes `.plasmoid` archives, QML caches, Python caches, and large local video files.
- `.ai-adapters/README.md` — Active AI adapters registry.
- `.cursor/rules/aief.mdc` — Cursor adapter rule.
- `.github/copilot-instructions.md` — GitHub Copilot adapter rule.

### Memory (`context/`)
- `context/INDEX.md` — Navigation index.
- `context/PROJECT_PROFILE.yaml` — Verified environment, packages, modules, and commands.
- `context/business/domain-model.md` — Product vision, desktop UX, and stage modes.
- `context/tech/architecture.md` — Plasma 6 Plasmoid architecture, performance budgets, and `Love` integration plan.
- `context/tech/REPO_SNAPSHOT.md` — This file.
- `context/experience/INDEX.md` — Searchable experience index.
- `context/experience/lessons/plasma6-testing-without-sdk-and-kcm-combos.md` — Isolated testing with `plasmawindowed` + `qmllint` and defensive KCM bindings.
- `context/experience/lessons/plasma6-ksysguard-and-battery-telemetry.md` — Verified KSysGuard sensor IDs, hardware-agnostic `BatteryControlModel`, and passive `HoverHandler` architecture.
- `context/experience/lessons/plasma6-mpris2-and-lazy-media-stage.md` — Native `Mpris2Model` priority targeting `CustomMusicPlayer` and nested lazy `MediaStage` resource discipline.
- `context/experience/lessons/kumo-pet-physics-idle-zero-fps.md` — Stable plugin ID rename strategy (`KStage`) and `Idle = 0 FPS` `FrameAnimation` physics for `Kumo`.
- `context/experience/lessons/plasma6-webengine-love-stage-and-pet-autonomy.md` — Qt 6 `WebEngine.script()` singleton, `DocumentCreation` 0-FPS rAF pause gate for `LoveStage`, and zero-idle-FPS autonomous pet roaming.
- `context/experience/reports/2026-12-aief-adoption.md` — Initial AIEF L3 bootstrap & Love inspection report.
- `context/experience/reports/2026-12-phase5-love-and-pet-autonomy.md` — Phase 5 milestone report (Love HTML5 scenes + Kumo autonomous roaming & expressions).
- `context/experience/reports/2026-12-phase6-colors-quickbar-and-pixel-universe.md` — Phase 6 milestone report (granular all-text color theming + `StageQuickBar` + 22-character pixel-art catalog).
- `context/experience/reports/2026-12-phase7-public-release-packaging.md` — Phase 7 milestone report (public portability polish, universal MPRIS2, 44 real-name pixel-art pets, 1:1 pure pixel expressions, and 52 KB `.plasmoid` packaging).

### Workflow & Standards
- `workflow/INDEX.md`, `workflow/phases/proposal.md`, `workflow/phases/design.md`, `workflow/phases/implement.md`, `workflow/phases/review.md`.
- `docs/standards/agent-spec.md`, `docs/standards/command-spec.md`, `docs/standards/skill-spec.md`, `docs/standards/patterns/phase-router.md`, `docs/standards/patterns/context-loading.md`, `docs/standards/patterns/experience-mgmt.md`.

## Verified Local Runtime (CachyOS Linux)
- **Desktop / Session:** `KDE` (`plasma-desktop 6.8.2-1.1`), `wayland`
- **Qt6 Modules Installed:**
  - `qt6-declarative 6.12.0-3.1`
  - `qt6-multimedia 6.12.0-1.1`
  - `qt6-webengine 6.11.3-2`
  - `qt6-svg 6.12.0-1.1`
  - `qt6-shadertools 6.12.0-1.1`
- **KDE Libraries / Tools Installed:**
  - `libksysguard 6.8.2-1`
  - `ksystemstats 6.8.2-1.1`
  - `layer-shell-qt 6.8.2-1.1`
  - `/usr/bin/kpackagetool6`
  - `/usr/bin/plasmawindowed` (isolated Plasmoid test window — no `plasma-sdk` required)
  - `/usr/bin/qmllint` (Qt 6.12 static QML linter)
- **Optional Dev Package:** `plasma-sdk` (`plasmoidviewer`, installable via `sudo pacman -Syu plasma-sdk`).

## Verified External Integration Targets
- **`/home/phame/Documentos/github/Love`:** 18 zero-dependency interactive HTML5 Canvas scenes under `/home/phame/Documentos/github/Love/web/` (*aleatorio*, *carta*, *corazon*, *corazon_3d*, *corazon_mariposas*, *cyber_page*, *espiral_flor*, *Flor*, *gatito*, *kokoro*, *lirio_arana*, *loto*, *neo_galaxia*, *Para_Ti*, *peces_koi*, *rose_3d*, *sunflower*, *vela*) with shared UI/math helpers (`/home/phame/Documentos/github/Love/web/shared/scene-ui.css` and `/home/phame/Documentos/github/Love/web/shared/scene-ui.js`).
- **`/home/phame/.local/bin/custom-music-player`:** Pham's PyQt6 Custom Floating Music Player (`custom-music-player.desktop` autostart), exposing native MPRIS2 D-Bus service `org.mpris.MediaPlayer2.CustomMusicPlayer` (`Identity: "Custom Music Player"`, `DesktopEntry: "custom-music-player"`), consumable with zero polling via `/usr/lib/qt6/qml/org/kde/plasma/private/mpris/`.

## Active Commands
- `qmllint -I /usr/lib/qt6/qml contents/ui/main.qml contents/ui/components/CoreClock.qml contents/ui/components/HealthEngine.qml contents/ui/components/HealthStrip.qml contents/ui/components/MusicBridge.qml contents/ui/components/MusicBar.qml contents/ui/components/PixelPetCanvas.qml contents/ui/components/StageQuickBar.qml contents/ui/stages/MediaStage.qml contents/ui/stages/PetStage.qml contents/ui/config/configClock.qml contents/ui/config/configAppearance.qml contents/ui/config/configHealth.qml contents/ui/config/configStage.qml contents/ui/config/configMusic.qml contents/config/config.qml`
- `./scripts/build-plasmoid.sh` (lints all QML + builds `dist/org.pham.widget-v0.7.0.plasmoid`)
- `./install.sh` (installs or upgrades `org.pham.widget` automatically)
- `kpackagetool6 -t Plasma/Applet -i .` / `kpackagetool6 -t Plasma/Applet -u .`
- `plasmawindowed org.pham.widget`
- `python3 scripts/aief.py doctor`
- `python3 scripts/aief.py validate refs`
