# Lesson: Stable Plugin ID on Widget Rename (`KStage`) & Idle = 0 FPS Pet Physics (`Kumo`)

## Context
During Phase 4, the widget was named **KStage** and the interactive desktop pet was named **Kumo** (`contents/ui/stages/PetStage.qml`).

## Verified Patterns
1. **Preserve `KPlugin.Id` (`org.pham.widget`) when branding `KPlugin.Name` (`KStage`):**
   - Updating `Name` / `Name[es]` in `metadata.json` rebrands the widget everywhere in KDE Plasma (Add Widgets, Configure dialog, tooltips) while keeping existing desktop geometry and saved user preferences in `plasma-org.kde.plasma.desktop-appletsrc` 100% intact.
2. **True `Idle = 0 FPS` physics via conditional `FrameAnimation`:**
   - Gate `FrameAnimation` with `running: root.isAirborne && !root.isLifted` and clamp `frameTime` (`Math.min(0.035, Math.max(0.004, frameTime))`) so frame hitches never teleport the pet out of bounds.
   - Once landing bounce velocity falls below threshold, snap to `floorY` and set `isAirborne = false`, stopping per-frame CPU/GPU physics work completely until the next drag/poke.
3. **Click vs drag disambiguation (`6 px` threshold):**
   - Tracking pointer travel distance inside `MouseArea` cleanly separates quick pokes (< 6 px → non-repeating random reactions + rapid-poke tickle easter egg) from lift-and-throw drags (≥ 6 px → velocity-sampled throw + pendulum tilt).
4. **Compact widget auto-fit & data-driven 16×16 Pixel-Art Engine:**
   - Compute `effectivePetSize = Math.max(44, Math.min(petSize, height - 10))` so even on compact desktop widget boxes (e.g., `400×336` with a large 65 pt clock) the pet never gets clipped or pushed off-screen.
   - Keep pixel-art sprites in a `.pragma library` registry (`contents/ui/stages/pixelPets.js`) rendered by `contents/ui/components/PixelPetCanvas.qml` with `imageSmoothingEnabled = false` and event-only `requestPaint()` (0 FPS at rest), making future Anime/Series/Movies additions pure data entries.
