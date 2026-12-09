# Changelog — KStage (`org.pham.widget`)

## v0.9.1 — Pet Subsystem Audit & Wayland / Windows Stability
- **Rock-Solid Wayland `LayerShell` Free-Roam (`FreePetWindow.qml`):** Switched to `AnchorBottom | AnchorLeft` with `exclusionZone: 0`, `activateOnShow: false`, live surface-origin synchronization (`surfaceIsFullScreen` + `lockedCompactOriginX`), post-landing shrink grace delay, and KWin-native `"on-screen-display"` / `"desktop"` scopes (omitting `Qt.Tool` on Wayland) to eliminate drag feedback loops, 1-frame teleports, and KWin/HyprKwin/AnimatedTiling resize-zoom morphs.
- **Un-Rotated Pointer Handling (`PetStage.qml`):** Moved `petMouse` outside transformed `petActor` and expanded it over the static canvas during drag so `liftTilt`, `spinAngle`, and `squashX/Y` never distort drag coordinates or trigger false drags on clicks.
- **Expression, Physics & Autonomy Fixes (Linux + Windows):**
  - Fixed `effectiveExpression` precedence so hopping poke reactions display their real facial expressions (`love`, `wink`, `cheeky`, `cool`, `spin`, `tickled`, etc.) while `"falling"` is reserved for thrown/dropped falls.
  - Replaced elastic landing overshoot with crisp non-overshooting `OutCubic` settle on both Plasma 6 and Windows.
  - Fixed `onPressed` animation-stop race, mid-air `sleepy` click freeze, `builtInKumo` face anchor conflict, `"proud"` outline pixel guard, and `paintEvent` bounds mutation in Windows.
  - Decoupled floating musical notes (`showMusicNotes`) from temporary reactions so autonomous strolling, hopping, and spontaneous expressions stay active both with and without music while notes keep drifting seamlessly.

## v0.9.0 — Full-Screen Free-Roaming Pet (KDE Plasma 6 Wayland/X11 + Windows)
- **Independent Free-Roaming Pet Window (`contents/ui/stages/FreePetWindow.qml` & `windows/free_pet_window.py`):** The pet now roams, jumps, and can be grabbed and tossed freely across the **entire screen** without enlarging the clock widget!
  - Uses native `org.kde.layershell` (`LayerShell.Window`) on KDE Plasma 6 Wayland (with automatic X11 fallback) and a transparent click-through-outside frameless window on Windows 10/11 (multi-monitor aware).
  - Bounces off real screen edges and lands directly above your taskbar/panel (`desktopAvailableHeight` / `availableGeometry`).
  - Adds **Mascota libre por toda la pantalla** (`petFreeRoam`, enabled by default) and **Siempre visible encima de ventanas** (`petAlwaysOnTop`) toggles in both KDE and Windows settings; disabling free-roam cleanly docks the pet back inside the widget box.

## v0.8.0 — Windows Desktop Edition (`windows/` + Automated `.exe` CI)
- **Native Windows 10/11 Port (`windows/`):** Lightweight PyQt6 frameless transparent desktop widget (`WindowStaysOnBottomHint` + System Tray + lock/move/resize + optional Windows Startup Registry integration).
- **Zero-Duplication Shared Catalog:** `windows/pets_loader.py` loads all **44 pixel-art characters** directly from `contents/ui/stages/pixelPets.js`.
- **Full Feature Parity:** Exact 1:1 `18×18` pixel-art renderer (`windows/pixel_pet_canvas.py`), `Idle = 0 FPS` gravity/bounce physics + autonomous roaming + 4 floating musical notes (`windows/pet_stage.py`), lazy Image/GIF/Video stage (`windows/media_stage.py`), quiet `psutil` vitals (`windows/health_monitor.py`), Windows SMTC music controls (`windows/music_bridge.py`), and native 5-tab Settings dialog (`windows/config_dialog.py`).
- **Automated Windows `.exe` Build:** Added `windows/build.bat` and `.github/workflows/build-windows.yml` to compile and attach `KStage-Windows.exe` automatically on every `v*` release tag.

## v0.7.0 — Public Release Readiness
- **Universal MPRIS2 Music Integration:** Default mode switched to automatic (`any`) working out of the box with Spotify, browsers, Elisa, VLC, Rhythmbox, and any MPRIS2 player, plus a configurable preferred-player filter (`musicPreferredPlayer`) keeping full backward compatibility.
- **Public UI Polish:** Generalized labels (`Salud del Equipo`, universal placeholders) and removed personal paths and heavy `QtWebEngine` dependencies so KStage installs cleanly on any KDE Plasma 6 distribution.
- **Packaging & Docs:** Added MIT `LICENSE`, `README.md`, `CHANGELOG.md`, 1-command `install.sh`, and `scripts/build-plasmoid.sh` to build clean `.plasmoid` archives for KDE Store / GitHub Releases.

## v0.6.0 — Granular All-Text Colors, Quick-Switcher Dock & 44 Pixel-Art Pets
- **All-Text Color System:** Independent colors for Clock, Date/Day, Greeting & AM/PM, System Health, Music/Bubbles, and Accent, with 14 curated palettes (including dark-ink themes for light wallpapers), 16 quick swatches, native `ColorDialog` pickers, and adaptive live preview.
- **Desktop `StageQuickBar`:** Hover-only floating pill (`Reloj · Mascota · Media`) for 1-click lazy stage switching with zero layout shift.
- **44 Pixel-Art Companions:** Expanded `pixelPets.js` across 5 balanced categories (*Animales* 14, *Anime* 8, *Gaming* 8, *Fantasía* 8, *Cine y Series* 6) with real character names and category filtering.
- **Pure 1:1 Pixel-Art Facial Engine:** Unified `18×18` uniform pixel grid (`cell × cell`, zero mixels, zero ghost eyes, crisp 2-px closed eyelids on wink/cheeky/sleepy/blink) across 18 facial expressions and 4 staggered floating musical notes.

## v0.4.0 – v0.5.0 — KStage Branding & Autonomous Kumo Pet
- Branded Plasmoid as **KStage** while preserving stable plugin ID `org.pham.widget`.
- Added interactive `PetStage` with `Idle = 0 FPS` gravity/bounce physics, drag/lift/throw, full-zone autonomous roaming, playful hops, spontaneous expressions, laptop-health moods, and MPRIS2 groove mode.

## v0.1.0 – v0.3.0 — Core Clock, Quiet Telemetry & Lazy Media/Music
- Transparent KDE Plasma 6 `NoBackground` desktop stage with customizable clock/date and dual system font pickers.
- Unobtrusive KSysGuard + `BatteryControlModel` system vitals (`smart`, `hover`, `subtle`, `off`).
- Lazy-loaded `MediaStage` (Image, AnimatedImage GIF/WebP, QtMultimedia Video with battery auto-pause) and event-driven `MusicBridge` + `MusicBar`.
