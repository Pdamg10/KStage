# Lesson — Qt 6 `WebEngine.script()`, 0-FPS Canvas Pause, and Zero-Idle-FPS Pet Autonomy

## Context
Captured Qt 6 WebEngine lessons from the Phase 5 prototype (subsequently removed in favor of a lightweight, public-ready Plasmoid with zero `QtWebEngine` dependency) alongside the `contents/ui/stages/PetStage.qml` autonomous roaming and spontaneous expressions architecture.

## Key Pitfalls & Verified Solutions

### 1. Qt 6 `QtWebEngine` Singleton Name is `WebEngine`, NOT `QtWebEngine`
- **Pitfall:** Calling `QtWebEngine.script()` passes `qmllint` silently (unqualified JS lookup inside `Component.onCompleted`) yet throws `ReferenceError: QtWebEngine is not defined` at runtime.
- **Root Cause:** In `/usr/lib/qt6/qml/QtWebEngine/plugins.qmltypes`, `QQuickWebEngineSingleton` is exported as `QtWebEngine/WebEngine 6.0`.
- **Rule:** Always construct `QWebEngineScript` values with `WebEngine.script()`, insert them into `webView.userScripts.insert(...)`, and **bind `webView.url` inside `Component.onCompleted` AFTER inserting `userScripts`** so `WebEngineScript.DocumentCreation` runs on the very first page load.

### 2. Universal True 0-FPS Pause for Any HTML5 Canvas Scene
- **Problem:** Relying solely on dispatching `Space` keydown or clicking `#btnPause` can diverge across 18 different HTML5 scenes, and `WebEngineView.LifecycleState.Frozen` only freezes hidden views.
- **Solution:** Inject a tiny `DocumentCreation` script wrapping `window.requestAnimationFrame` with a queue (`window.__kstageSetPaused(bool)`). When paused (by user click or laptop battery auto-pause), queued callbacks stop executing immediately (**0 FPS** while keeping the last rendered frame crisp on screen) and resume cleanly in place when unpaused.

### 3. Organic Autonomous Pet Roaming Without Breaking `Idle = 0 FPS`
- **Pattern:** Drive pet autonomy with a low-frequency single-shot/re-randomized `Timer` (3.6–7.8 s between actions, initial 2.6 s start) dispatching discrete behaviors:
  1. **Full-zone stroll** (`startAutonomousStroll`) scaling `NumberAnimation` duration to distance + a walking-only `walkBobAnim` (`running: wanderMoveAnim.running`, resetting to `0` on stop).
  2. **Playful hop** (`startAutonomousHop`) reusing the gated `FrameAnimation` physics loop (`running: isAirborne && !isLifted`).
  3. **Spontaneous random expressions** (`triggerSpontaneousAction`) covering curious look-around, happy wiggle, cozy nap, shy blush, spin, stretch, and mini-hop — respecting urgent laptop-health alerts (`hot`, `low_battery`) so autonomous chatter never masks warnings.
- **Invariant Verified:** Between discrete actions, zero `FrameAnimation` or infinite `SequentialAnimation` loops run (`Idle = 0 FPS`).

## Verification
- `qmllint` on all 16 QML files: 0 errors, 0 warnings.
- Offscreen `qml6` smoke tests verified `PetStage` strolling/hopping/expressing and `LoveStage` discovering all 18 scenes, loading `/home/phame/Documentos/github/Love/web/gatito.html` cleanly, toggling 0-FPS pause, and advancing to `/home/phame/Documentos/github/Love/web/kokoro.html` with 0 JS errors.
- `kpackagetool6 -t Plasma/Applet -u .` + `plasmawindowed org.pham.widget` smoke test succeeded cleanly.
