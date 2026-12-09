# Domain Model — Widget

## Product Vision
A single, customizable, interactive **KDE Plasma 6 desktop widget** for Pham's CachyOS laptop that stays calmly behind open windows (like an interactive idle/desktop companion) without stealing attention or draining RAM, CPU, or GPU.

## Core Experience Pillars

### 1. Non-Intrusive Desktop Presence
- Lives on the **KDE Plasma Desktop** (behind application windows, never obstructing active work).
- Transparent background (`NoBackground`) with optional soft glass/card framing if the user enables it.
- Clean, symmetrical, cognitively sustainable layout.

### 2. Customizable Clock, Day & Date (Always Available)
- Displays time (12h/24h, optional seconds), weekday, and formatted date.
- User-configurable font family, size, color, alignment, opacity, and positioning relative to the visual stage.

### 3. Quiet Laptop Health ("Vida de la laptop")
- Tracks essential vitals: **CPU usage**, **RAM usage**, **CPU/system temperature**, and **Battery level / charging state**.
- **Anti-intrusion design:** Hidden or minimal by default. Surfaces only via:
  1. Gentle periodic peek (configurable interval, e.g., every few minutes for a few seconds),
  2. Explicit hover or click on the widget,
  3. Threshold alerts (e.g., high temperature, low battery, heavy RAM/CPU load).
- Optionally drives subtle reactions in **Pet Mode** (e.g., sweating when hot, sleepy when battery is low, hyped/busy under heavy CPU).

### 4. Custom Music Player Integration (MPRIS2)
- Connects natively (event-driven, zero polling) to Pham's **Custom Floating Music Player** (`org.mpris.MediaPlayer2.CustomMusicPlayer`, installed at `/home/phame/.local/bin/custom-music-player`), with optional fallback to any active MPRIS2 player.
- Shows a clean, unobtrusive mini music module (cover art, track title, artist, Previous / Play-Pause / Next, click to `Raise()` the player window) that hides or minimizes automatically when stopped.
- Feeds live `isPlaying` state into **Pet Mode** so the desktop pet can react/groove when music is playing.

### 5. Swappable Interactive Visual Stage (One Active Mode at a Time)
Only the selected mode is loaded in memory:

| Mode | Capabilities | User Controls |
|---|---|---|
| **Pet (`pet`) — Kumo & Pixel-Art Catalog** | Interactive desktop companion with an extensible pixel-art catalog (**44 characters** across *Animales* [14], *Anime* [8], *Gaming* [8], *Fantasía* [8], & *Cine y Series* [6] with category filter) + built-in Kumo vector cloud + custom PNG/WebP/GIF sprites; grab/lift/throw with gravity & bounce (`Idle = 0 FPS`), full-zone autonomous roaming with walk bob & playful hops, **18 pure uniform pixel-art facial expressions** (rendered strictly on an integer `32×32` grid with zero mixed pixel sizes or clashing emojis) across 13 autonomous actions & 12 poke reactions + tickle easter egg, laptop-health moods, and music-playing groove with 4 staggered floating musical notes. | Drag/lift/throw, click/poke, category filter & species picker with live preview, custom sprite picker, size, autonomous roam/health/music/bubble toggles, 1-click desktop `StageQuickBar`. |
| **Media (`media`)** | Static image, animated GIF/WebP, or local video loop. | Play/pause, next/previous or file/folder picker, fit/scale, mute/auto-pause on battery. |
| **Minimal (`none`)** | Clock/date + quiet health only (minimum possible resource footprint). | Layout & theme settings. |

## Customization Contract
- Every visual & behavioral option should be editable from KDE Plasma's native **Configure Widget** dialog (`Plasmoid.configuration`) without editing source files.
- Supporting user-provided custom sprites, local media folders, universal MPRIS2 players, and full per-element typography/color controls makes KStage portable and ready for any KDE Plasma 6 user (no personal paths or heavy optional `QtWebEngine` dependency).
