# Lesson: Native Plasma 6 MPRIS2 Custom Player Priority & Nested Lazy MediaStage

## Context
Phase 3 integrated Pham's PyQt6 Custom Floating Music Player (`org.mpris.MediaPlayer2.CustomMusicPlayer`, `desktopEntry: "custom-music-player"`) and a multi-format desktop media stage (Image, GIF/WebP, Video) while maintaining strict RAM/CPU/GPU discipline.

## Verified Patterns
1. **Targeting a specific MPRIS2 player with `org.kde.plasma.private.mpris`:**
   - `Mpris2Model` exposes `identity`, `desktopEntry`, and `container` (`PlayerContainer`) roles on every row, with `row 0` acting as the Multiplexer.
   - Using an `Instantiator` over `Mpris2Model` tracks `custom-music-player` dynamically via signals (`onRowsInserted`, `onRowsRemoved`, `onDataChanged`) with zero polling, supporting `custom_priority`, `custom_only`, `any`, and `off` (unloaded via outer `Loader`).
   - Calling `activePlayer.Raise()` brings Pham's Custom Floating Music Player directly to the foreground on album cover or title click.
2. **Double-layered lazy loading for `MediaStage`:**
   - First `Loader` in `contents/ui/main.qml` unloads `contents/ui/stages/MediaStage.qml` completely when `stageMode !== "media"`.
   - Inner `Loader` blocks inside `contents/ui/stages/MediaStage.qml` instantiate `MediaPlayer` + `VideoOutput` ONLY when the active file is a video (never when showing a static image or GIF), and automatically stop playback in `Component.onDestruction`.
   - Binding `onBattery` from `contents/ui/components/HealthEngine.qml` enables automatic pause for animated GIFs and videos when unplugged.
