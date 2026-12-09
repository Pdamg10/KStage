# Experience Index

> Searchable index of lessons, pitfalls, and reusable patterns for **Widget**.
> Format: keyword | file | summary

## By Domain

| Keywords | File | Summary |
|----------|------|---------|
| plasma-sdk, pacman, 404, plasmawindowed, qmllint, kcm, combobox, hex-color, timer, gpu | lessons/plasma6-testing-without-sdk-and-kcm-combos.md | Test Plasmoids isolated via `kpackagetool6` + `plasmawindowed` + `qmllint` (no `plasma-sdk` needed), bind KCM ComboBoxes declaratively with `onActivated`, guard hex colors, and align clock timers to minute boundaries. |
| ksysguard, sensors, battery, ksystemstats, hoverhandler, fonts, telemetry, mood | lessons/plasma6-ksysguard-and-battery-telemetry.md | Use standardized `cpu/all/*` + `memory/physical/usedPercent` KSysGuard sensors with `updateRateLimit`, `BatteryControlModel` for hardware-agnostic battery, passive `HoverHandler`, and dual `Qt.fontFamilies()` selectors. |
| mpris, music, custom-music-player, media, video, gif, loader, folderlistmodel, battery-pause | lessons/plasma6-mpris2-and-lazy-media-stage.md | Prioritize `org.mpris.MediaPlayer2.CustomMusicPlayer` via event-driven `Mpris2Model` + `Instantiator`, and double-lazy-load `Image`/`AnimatedImage`/`MediaPlayer` with automatic battery pause. |
| kstage, kumo, pet, physics, frameanimation, idle-zero-fps, drag, gravity, rename, plugin-id | lessons/kumo-pet-physics-idle-zero-fps.md | Preserve `KPlugin.Id` (`org.pham.widget`) when renaming to `KStage` so saved desktop config survives, and gate `FrameAnimation` gravity/bounce strictly on `isAirborne` for true `Idle = 0 FPS`. |
| love, webengine, qtwebengine, webengine-script, canvas, raf, pause, battery, pet, autonomy, wander | lessons/plasma6-webengine-love-stage-and-pet-autonomy.md | Use `WebEngine.script()` (not `QtWebEngine`) before binding `url` for `DocumentCreation` 0-FPS rAF pause in `LoveStage`, and schedule discrete pet roam/hop/expression actions for `Idle = 0 FPS`. |

## Recent Reports

| Date | File | Topic |
|------|------|-------|
| 2026-12 | reports/2026-12-aief-adoption.md | Initial AIEF L3 bootstrap, CachyOS / KDE Plasma 6.8.2 runtime verification, and `/home/phame/Documentos/github/Love` HTML5 scene integration audit. |
| 2026-12 | reports/2026-12-phase5-love-and-pet-autonomy.md | Phase 5 milestone: lazy-loaded `LoveStage` for 18 interactive HTML5 Canvas scenes + `PetStage` autonomous full-zone roaming and spontaneous random expressions (`v0.5.0`). |
| 2026-12 | reports/2026-12-phase6-colors-quickbar-and-pixel-universe.md | Phase 6 milestone: granular all-text color system (14 palettes + `ColorDialog`), hover `StageQuickBar` 1-click switcher, and 22-character pixel-art catalog with category filter (`v0.6.0`). |
| 2026-12 | reports/2026-12-phase7-public-release-packaging.md | Phase 7 milestone: public release readiness (`v0.7.0`), universal MPRIS2 player selector, 44 real-name pixel-art pets with pure 1:1 expressions, MIT docs, `install.sh`, and 52 KB `.plasmoid` packaging. |
