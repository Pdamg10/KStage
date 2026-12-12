# Changelog — KStage (`org.pham.widget`)

## v0.9.5 — Windows Fast Startup (`--onedir` Portable), Runtime Optimization & Official Cross-Platform KStage Icon
- **Fast Windows Startup & Portable Packaging (`windows/build.bat`, `.github/workflows/build-windows.yml`, `windows/main.py`):**
  - Added fast-launch `--onedir` **`KStage-Windows-Portable.zip`** (zero `%TEMP%` extraction on startup, ~1–2 s launch) alongside a lean `--onefile` `KStage-Windows.exe` with unused Qt6/stdlib modules excluded while preserving `--collect-all winrt`.
  - Deferred tray, `HealthMonitor` (background daemon thread), `MusicBridge` (non-blocking background WinRT import + asyncio loop), and stage loading until after `win.show()` paints the clock, plus lazy imports for `ConfigDialog` and stages.
- **Smooth Win32 Runtime Performance (`windows/`):**
  - Added 96-entry LRU `QPixmap` sprite cache in `pixel_pet_canvas.py` (~26 ms/frame → ~0.01 ms/frame).
  - Read SMTC album art streams only on track/artist/album change and split `progress_changed` from full `changed` updates (zero redundant `setStyleSheet()` or `_round_pixmap()` every 1.5 s).
  - Replaced CPU-blur `QGraphicsDropShadowEffect` on clock labels with direct-painted `_ShadowLabel`, cached QSS/fonts/cover renders, coalesced Win32 drag moves (~60 Hz), added adaptive 16/33 ms pet note loop (`Idle = 0 FPS`), cached `QFontDatabase.families()` in `ConfigDialog`, and optimized GIF frames in `MediaStageWidget`.
- **Official Cross-Platform KStage Icon (Linux + Windows):**
  - Designed custom vector KStage icon (Kumo with lavender-cyan headphones, minimal desktop clock pill, sparkle & music note) shipped as `contents/icons/kstage.{svg,png}` (wired into `metadata.json`, `contents/ui/main.qml`, and `install.sh` Freedesktop `hicolor` installation) and standalone 7-size multi-resolution `windows/assets/kstage.ico` (embedded in `KStage-Windows.exe`, Windows Taskbar `AppUserModelID`, dialogs, and System Tray).

## v0.9.4 — Fix Windows SMTC Music & Video Detection in Bundled `.exe`
- **Bundled WinRT Projections (`windows/requirements.txt`, `windows/build.bat`, `.github/workflows/build-windows.yml`):** Added missing `winrt-Windows.Foundation.Collections` and `winrt-Windows.Media` packages, switched PyInstaller from partial `--hidden-import` flags to `--collect-all winrt` so all native WinRT `.pyd`/DLL projections bundle inside `KStage-Windows.exe`, and added a live Windows CI SMTC smoke test step.
- **Persistent SMTC Worker & Firefox AUMID Support (`windows/music_bridge.py`):** Replaced per-poll `asyncio.run()` thread creation with a single persistent background asyncio loop reusing `SessionManager`, added defensive `get_sessions()` / `playback_type` guards, added Windows Firefox hash AUMIDs (`308046B0AF4A39CB`, `E7CF176E110C211B`), and added deduplicated error diagnostics (`%APPDATA%\KStage\smtc_debug.log`).

## v0.9.3 — Instant `"¡plop!"`, 1:1 Pixel-Art Dance & Video Tablet Mode + Standalone Windows Edition Overhaul
- **Instant Landing `"¡plop!"` (Linux + Windows):** Fires immediately on first floor contact (zero multi-bounce or Wayland `shrinkDelayTimer` lag), rendering inline inside the full-screen canvas with seamless handoff to click-through `effectsWin`.
- **1:1 Pixel-Art Dance Choreography (Linux + Windows):** Discrete 4-move integer-pixel choreography (*Side-Step Shuffle*, *Rhythm Hop & Turn*, *Disco Paw Wave*, *Happy Double-Hop*) in organic `9.5–15.5 s` bursts mixed seamlessly with autonomous strolling, hops, and random expressions while headphones and floating musical notes stay active.
- **Seated Video Tablet Mode (Linux MPRIS2 + Windows SMTC):** Automatic music-vs-video classification seats the pet calmly holding a glowing `10×6` pixel-art tablet (`8×4` live animated screen cycling 3 looping 8-bit mini-shows: platformer runner, space rocket, sunset ocean) with character-colored pixel paws (verified 0/44 eyes occluded) plus a seated tablet for vector Kumo.
- **Complete Linux vs. Windows Decoupling:** Added standalone `windows/pets_catalog.json` and removed all cross-directory references from `windows/` and `.github/workflows/build-windows.yml` so editing either platform never breaks the other.
- **Windows PyQt6 Visual & Functional Audit Fixes:**
  - Fixed Win32 layered-window transparent hover flicker (`alpha=1` cohesive hit-testing) and moved the QuickBar to a floating top overlay (`0 px` layout jump).
  - Fixed `clockPosition` (`top`/`center`/`bottom`), long music title elision, and off-screen monitor startup recovery.
  - Fixed `FreePetWindow` multi-monitor dead-space clamping, non-focus-stealing overlay flags, and removed `paintEvent` geometry mutations.
  - Fixed SMTC thread pile-up (`_in_flight` lock), zero-lag `_state_ready` signal delivery, and safe `DataReader` thumbnail reading.
  - Fixed `MediaStage` GIF scaling (`QSizePolicy.Ignored`) + rounded corners/opacity, and `ConfigDialog` 2×8 DPI-safe swatches + dynamic Stage tab row visibility.

## v0.9.2 — Zero-Clip 360° Spin, Consecutive-Throw Anti-Flicker, Config Dialog Overhaul, Eye Contrast Audit & Customizable Music Player (Linux + Windows)
- **Full-Body 360° Spin Without Square Clipping (Linux + Windows):** Separated `liftTilt` (`origin.y = 0.25`) from centered `spinAngle` (`origin.y = 0.5`) and paired 360° flips with a smooth mid-air tuck (`spinScale: 1.0 → 0.72 → 1.0`) so the entire pet body rotates visibly inside the exact pet-sized window without clipping or adding click-blocking invisible margins.
- **Consecutive-Throw Anti-Flicker (`FreePetWindow.qml` & `PetStage.qml`):** Kept the stationary Wayland full-screen canvas active across rapid re-grabs, mid-air catches, and a `700ms` post-landing settle window (`needsFullScreen` includes `isGrabbed || isAirborne` while expanded) and hid `effectsWin` during throws to eliminate double-resize flickers.
- **KDE Plasma 6 Config Dialog Overhaul (`contents/ui/config/*.qml`):**
  - Replaced 800+-font `ComboBox` dumps (which choked `org.kde.desktop/ComboBox`'s non-virtualized `Menu`) with curated installed font lists + native `FontDialog` pickers.
  - Added explicit `wideMode` and `Layout.maximumWidth` bounds on `Kirigami.FormLayout`, `ComboBox`, wrapping `Label`, and `Flow` items to eliminate horizontal overflow (`1288px` → clean fit).
  - Standardized all 19 `ComboBox`es on reactive `Binding on currentIndex` + `valueRole: "value"` + `onActivated`, removing competing imperative overrides.
- **High-Contrast Pixel-Art Eye Audit Across All 44 Characters (Linux + Windows):** Fixed low-contrast/invisible eyes on `spin`/`excited`/`heavy` (22 light/yellow pets), `surprised`/`lifted`/`falling` (light and dark faces), `shy`/`tickled` (anchored safely for Baymax/Kirby), `grumpy` brow slant (`\ /`), `cool` sunglasses on dark faces, and eye-socket-scoped `'e'` clearing (preserving Creeper's mouth), plus persistent music headphones on Windows.
- **Rich Music Player Customization (Linux MPRIS2 + Windows SMTC):** Added 4 visual styles (`card`, `pill`, `transparent`, `vinyl` with spinning cover while playing), 3 sizes (`compact`, `normal`, `large`), 3 widget positions (`above_clock`, `below_clock`, `bottom`), 3 cover shapes (`rounded`, `circle`, `square`), max width, background opacity, corner radius, custom card/accent colors, interactive click-to-seek progress bar, scroll-wheel volume (Linux), granular visibility toggles, and live preview in settings.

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
