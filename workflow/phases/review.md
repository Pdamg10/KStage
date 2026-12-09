# Phase 4: Review

Verify stability, resource discipline, and documentation integrity before closing a task.

## Checklist
1. **Zero `plasmashell` regressions:** No uncaught QML errors, binding loops, or console spam.
2. **Resource sanity:** Switching modes frees inactive loaders; resting pet uses 0 physics ticks; telemetry stays unobtrusive.
3. **Configuration persistence:** Settings survive widget reload without reverting or breaking layout.
4. **AIEF integrity:** `python3 scripts/aief.py doctor` passes with 0 errors and 0 broken references.
5. **Repo hygiene:** No `.plasmoid` build archives, video test blobs (`*.mp4`), or cache files tracked in Git.
