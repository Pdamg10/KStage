# KStage (`Widget`) — AI Engineering Guide (AIEF L3)

This is the repository-level entry point for AI-assisted engineering on **KStage** (repo `Widget`, plugin ID `org.pham.widget`) — a modular, ultra-lightweight, highly customizable interactive desktop Plasmoid for **CachyOS Linux + KDE Plasma 6 (Wayland)** featuring Pham's desktop companion **Kumo**.

## Language & Communication
- Communicate with the user (Pham) in **Spanish**, always addressing her in feminine form.
- Keep technical identifiers, QML component names, KConfig keys, CLI commands, and file paths clean and consistent.

## Project Overview
- **One-liner:** An all-in-one transparent KDE Plasma 6 desktop widget for any Plasma 6 user combining customizable clock/date, unobtrusive system vitals (CPU, RAM, temperature, battery), MPRIS2 music controls, and a lazy-loaded interactive visual stage supporting an interactive pixel-art desktop pet and image/GIF/video playback.
- **Target environment (verified):** CachyOS Linux · KDE Plasma 6.8.2 · Wayland · Qt 6.12 (`qt6-declarative`, `qt6-multimedia`, `qt6-svg`, `qt6-shadertools`, `libksysguard`, `ksystemstats`, `kpackagetool6`).
- **Implemented roadmap:**
  - **Phase 1:** Plasma 6 Plasmoid skeleton (`NoBackground` desktop stage) + customizable clock/day/date + native KDE configuration dialog.
  - **Phase 2:** Non-intrusive laptop vitals via `org.kde.ksysguard.sensors` + UPower (quiet by default, hover/periodic peek, threshold alerts).
  - **Phase 3:** Modular lazy `Loader` stage + Media mode (Image / GIF / Video with play/pause & quick switcher) + native MPRIS2 music integration (`org.kde.plasma.private.mpris`).
  - **Phase 4:** Interactive Pet mode (drag/lift, gravity fall + landing animation, autonomous roaming, 18 facial expressions, poke/click reactions, health-linked & music-playing mood cues with floating musical notes).
  - **Phase 5–6:** Public-ready polish — granular all-text color theming (14 palettes + native `ColorDialog`), discreet hover `StageQuickBar` (`Reloj · Mascota · Media`), pure 1:1 `18×18` uniform pixel-art facial expressions engine (zero mixels, zero ghost eyes, zero clashing emojis), and expanded 44-character pixel-art catalog with real character names across *Animales* (14), *Anime* (8), *Gaming* (8), *Fantasía* (8), and *Cine y Series* (6).

## Quick Commands
- **Static QML lint check:** `qmllint -I /usr/lib/qt6/qml contents/ui/main.qml contents/ui/components/CoreClock.qml contents/ui/components/HealthEngine.qml contents/ui/components/HealthStrip.qml contents/ui/components/MusicBridge.qml contents/ui/components/MusicBar.qml contents/ui/components/PixelPetCanvas.qml contents/ui/components/StageQuickBar.qml contents/ui/stages/MediaStage.qml contents/ui/stages/PetStage.qml contents/ui/stages/FreePetWindow.qml contents/ui/config/configClock.qml contents/ui/config/configAppearance.qml contents/ui/config/configHealth.qml contents/ui/config/configStage.qml contents/ui/config/configMusic.qml contents/config/config.qml`
- **Install Plasmoid for current user:** `kpackagetool6 -t Plasma/Applet -i .`
- **Upgrade installed Plasmoid:** `kpackagetool6 -t Plasma/Applet -u .`
- **Preview Plasmoid isolated (already installed via `plasma-workspace`):** `plasmawindowed org.pham.widget`
- **Optional isolated viewer without installing (requires `plasma-sdk`):** `plasmoidviewer -a .`
- **Remove installed Plasmoid:** `kpackagetool6 -t Plasma/Applet -r org.pham.widget`
- **AIEF Health Check:** `python3 scripts/aief.py doctor`
- **AIEF Ref Validation:** `python3 scripts/aief.py validate refs`

## Engineering Invariants & Guardrails
1. **KDE Plasma 6 native APIs only:** Target `X-Plasma-API-Minimum-Version: 6.0` with JSON metadata, `org.kde.plasma.plasmoid`, `org.kde.kirigami`, and `org.kde.ksysguard.sensors`. Never copy Plasma 5 deprecated patterns (`metadata.desktop`, legacy `PlasmaCore.DataSource` shell loops).
2. **Protect `plasmashell` stability:** Widgets run inside the live desktop shell process. Avoid binding loops, unguarded null dereferences on sensors/config, or blocking calls on the UI thread. Always test in `plasmoidviewer` before deploying to the live desktop.
3. **Strict resource discipline (Low RAM / CPU / GPU):**
   - Only **one** stage mode (`pet`, `media`, or `none`) may be instantiated at a time via QML `Loader { active: ... }`. Inactive modes must be unloaded from memory.
   - **Idle = 0 FPS:** Pet physics loops must stop immediately when at rest; telemetry polls gently (5–10 s) and stays visually unobtrusive unless hovered, scheduled subtly, or crossing a threshold.
   - Video and animated GIF/WebP playback must expose pause/stop controls and automatic battery pause.
4. **Public distribution hygiene (zero personal paths or heavy optional dependencies):** Never hardcode local personal paths (`/home/phame/...`) or pull heavy optional dependencies like `QtWebEngine` into the Plasmoid; keep KStage portable for any KDE Plasma 6 user.
5. **Mandatory Post-Change Memory Sync (NON-NEGOTIABLE):** After completing **every** code, QML, config, architecture, or workflow change, update the affected memory files under `context/` before finishing:
   - Update `context/PROJECT_PROFILE.yaml`, `context/tech/architecture.md`, `context/tech/REPO_SNAPSHOT.md`, and/or `context/business/domain-model.md` when modules, files, settings, or commands change.
   - Add or update a lesson in `context/experience/lessons/` and index it in `context/experience/INDEX.md` whenever a bug, Plasma 6 / Wayland pitfall, or durable invariant is discovered.
   - Record major phase milestones in `context/experience/reports/` and index them in `context/experience/INDEX.md`.
   - Run `python3 scripts/aief.py validate refs` and `python3 scripts/aief.py doctor` to guarantee zero broken references.

## Auto-Behavior (AIEF L3)
- **Phase Routing:** Follow `docs/standards/patterns/phase-router.md` and `workflow/INDEX.md` (`proposal → design → implement → review`, applying skip conditions for small/non-architectural changes).
- **Selective Context Loading:** Follow `docs/standards/patterns/context-loading.md`:
  - Modes, UX, clock/date, unobtrusive health cues, pet interactions, Love scenes → `context/business/domain-model.md`
  - Plasma 6 Plasmoid structure, QML/Kirigami, KSysGuard sensors, lazy `Loader`, `QtMultimedia`, `QtWebEngine` → `context/tech/architecture.md` & `context/tech/REPO_SNAPSHOT.md`
  - Any non-trivial implementation or debugging → search `context/experience/INDEX.md` first.
- **Compounding Experience:** Follow `docs/standards/patterns/experience-mgmt.md` — keep `context/` synchronized after every change.

## Context & Workflow Entries
- Context Index: `context/INDEX.md`
- Project Profile: `context/PROJECT_PROFILE.yaml`
- Workflow Index: `workflow/INDEX.md`
- Standards & Patterns: `docs/standards/patterns/phase-router.md`, `docs/standards/patterns/context-loading.md`, `docs/standards/patterns/experience-mgmt.md`
- Tool Adapters: `.ai-adapters/README.md`
