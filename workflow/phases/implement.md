# Phase 3: Implement

Execute clean, incremental changes with safe verification checkpoints.

## Checklist
1. **Scoped edits:** Keep each QML component focused on a single responsibility under `contents/ui/`.
2. **Defensive bindings:** Avoid binding loops, null dereferences on sensor values, or blocking synchronous calls in the `plasmashell` UI thread.
3. **Isolated verification first:** Test in `plasmoidviewer -a .` (or QML syntax/import checks) before installing/upgrading in the live desktop via `kpackagetool6 -t Plasma/Applet`.
4. **Mandatory post-change memory sync:** Update `context/` files (`context/PROJECT_PROFILE.yaml`, `context/tech/REPO_SNAPSHOT.md`, `context/tech/architecture.md`, `context/business/domain-model.md`, and `context/experience/INDEX.md` if applicable).
5. **Run AIEF validation:** Execute `python3 scripts/aief.py doctor` and `python3 scripts/aief.py validate refs`.
