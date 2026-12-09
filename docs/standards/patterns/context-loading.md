# Pattern: Context Loading

> Load only the context relevant to the current task — no more, no less.

## Loading Strategy

| Task Involves | Auto-load |
|---------------|-----------|
| User experience, widget modes (Pet / Media / Love), clock/date, laptop health cues, customization | `context/business/domain-model.md` |
| KDE Plasma 6 Plasmoid structure, QML/Kirigami, KSysGuard sensors, lazy `Loader`, `QtMultimedia`, `QtWebEngine`, performance budgets | `context/tech/architecture.md` & `context/tech/REPO_SNAPSHOT.md` |
| Any non-trivial implementation, QML/Wayland debugging, or memory/GPU tuning | `context/experience/INDEX.md` (search for matches) |

## How to Apply

Reference this pattern in your `AGENTS.md` under the auto-behavior section.
Specify which context files map to which task types.
