# Phase 2: Design

Design a low-friction, low-resource KDE Plasma 6 architecture before writing code.

## Checklist
1. **Plasma 6 native APIs only:** Use Plasma 6 JSON metadata (`X-Plasma-API-Minimum-Version: 6.0`), `org.kde.plasma.plasmoid`, `org.kde.kirigami`, and `org.kde.ksysguard.sensors` — never Plasma 5 deprecated imports.
2. **Lazy lifecycle (`Loader`):** Ensure heavy visual modes (`MediaModule` video, `LoveModule` WebEngine, `PetModule` physics) are instantiated ONLY when active and destroyed cleanly when switched off.
3. **Idle = 0 FPS:** Physics loops (`FrameAnimation` / `Timer`) stop at rest; telemetry polls gently (5–10 s) or reacts to thresholds; media/web scenes support explicit pause and battery/idle throttling.
4. **Non-intrusive UX:** Respect clean visual hierarchy and `NoBackground` desktop aesthetics; telemetry stays quiet unless hovered, scheduled subtly, or crossing a warning threshold.
5. **Config schema (KConfig XML):** Every user-customizable option has a sensible default and typed KConfig entry.
