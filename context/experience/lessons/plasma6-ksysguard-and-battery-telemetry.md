# Lesson: KDE Plasma 6 KSysGuard Sensors, Hardware-Agnostic Battery & Passive Hover

## Context
During Phase 2 implementation on Pham's CachyOS Dell Intel laptop (KDE Plasma 6.8.2), querying live D-Bus `org.kde.ksystemstats1` at `/org/kde/ksystemstats1` showed that KSysGuard battery sensor IDs include hardware-specific serial numbers (e.g., `power/31017/chargePercentage`), whereas CPU/RAM/thermal aggregate IDs are standardized.

## Verified Patterns
1. **Standardized KSysGuard sensor IDs (safe across machines):**
   - `cpu/all/usage` (CPU total %)
   - `memory/physical/usedPercent` (RAM used %)
   - `cpu/all/averageTemperature` (CPU average °C)
   - Set `updateRateLimit: pollIntervalMs` (default 6000 ms) and bind `enabled` to user configuration so `"off"` mode completely unsubscribes from `ksystemstats`.
2. **Hardware-agnostic Battery via `org.kde.plasma.private.battery`:**
   - Use `BatteryControlModel` (`hasBatteries`, `percent`, `pluggedIn`) instead of hardcoding `power/<serial>/chargePercentage`. It is event-driven (zero polling) and portable across laptops.
3. **Passive hover detection for desktop widgets:**
   - Use `HoverHandler` (not `MouseArea`) on the root desktop stage so hover-reveal telemetry never intercepts pointer/drag/click events intended for future interactive Pet, Media, or Love stages.
4. **Dual user typography with dynamic `Qt.fontFamilies()` filtering:**
   - Keep separate `clockFontFamily` (expressive display digits) and `uiFontFamily` (crisp date, health, music, and stage labels), filtering curated font recommendations against `Qt.fontFamilies()` so the settings dropdown never shows missing fonts.
5. **Avoid overriding `Item.enabled` on custom QML helpers:**
   - Name custom enable flags distinctly (e.g., `monitoringEnabled` on `HealthEngine`) so Qt 6.12 does not emit `Member enabled overrides a member of the base object`.
6. **Mandatory `plasmashell` reload after `contents/config/main.xml` / QML / font updates:**
   - Upgrading an installed Plasmoid via `kpackagetool6 -t Plasma/Applet -u .` updates files on disk, but a running `plasmashell` process keeps the old `KConfigSkeleton` (`config.keys()`) and cached `contents/ui/main.qml` in RAM — causing newly added KConfig keys to be silently ignored by Plasma's *AppletConfiguration* dialog until `systemctl --user restart plasma-plasmashell` runs. Also remember to click **Aplicar** before switching config tabs in Plasma's Configure dialog.
