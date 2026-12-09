# Lesson: Plasma 6 Testing Without `plasma-sdk` & Defensive KCM Bindings

## Context
On CachyOS (rolling release), running `sudo pacman -S plasma-sdk` with a stale local package database triggers 404 download errors because mirrors prune older package versions. Meanwhile, `plasma-workspace` already ships `/usr/bin/plasmawindowed` and `qt6-declarative` ships `/usr/bin/qmllint`.

## Durable Patterns
1. **Isolated testing works out of the box without `plasma-sdk`:**
   - Lint first: `qmllint -I /usr/lib/qt6/qml contents/ui/main.qml ...`
   - Install/upgrade locally: `kpackagetool6 -t Plasma/Applet -i .` (or `-u .`)
   - Preview in an isolated window (never restarting `plasmashell`): `plasmawindowed org.pham.widget`
   - If `plasma-sdk` is ever wanted on CachyOS, always refresh mirrors and upgrade fully (`sudo cachyos-rate-mirrors && sudo pacman -Syu plasma-sdk`), never partial-upgrade with `-Sy`.
2. **Declarative `ComboBox` + safe hex colors in `KCM.SimpleKCM`:**
   - Bind `ComboBox.currentIndex` declaratively from `cfg_*` via a lookup helper and update `cfg_*` only inside `onActivated(index)` — this keeps the UI synced on initial async config load AND when clicking KDE's "Defaults" button without causing binding loops.
   - Validate user-typed hex colors (`/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/`) before assigning to QML `color` properties so partial edits never emit `plasmashell` QML warnings.
3. **Zero-FBO text legibility & minute-aligned clock ticks:**
   - Prefer a subtle offset shadow `Text` over `MultiEffect` Gaussian blur to avoid offscreen FBO GPU passes.
   - Schedule clock timers dynamically to the next minute boundary when `showSeconds` is false (1 wakeup/min instead of 60).
