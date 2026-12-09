# Workflow Index — Widget (AIEF L3)

Ordered engineering phase pipeline for non-trivial **Widget** tasks. Follow `docs/standards/patterns/phase-router.md` to decide which phases to run or skip based on task scope.

## Pipeline
1. **Proposal** (`workflow/phases/proposal.md`) — User/UX goal, affected widget mode (`Core`, `HealthEngine`, `PetModule`, `MediaModule`, `LoveModule`, `Config`), resource impact, and acceptance criteria.
2. **Design** (`workflow/phases/design.md`) — QML component tree, lazy `Loader` boundary, Plasma 6 API (JSON manifest, `Plasmoid.configuration`, `ksysguard.sensors`), Wayland constraints, and idle-zero CPU/GPU budget.
3. **Implement** (`workflow/phases/implement.md`) — Scoped QML/config changes, isolated testing (`plasmoidviewer` / `qmlscene` / `kpackagetool6`), syntax verification, and mandatory post-change memory sync (`context/`).
4. **Review** (`workflow/phases/review.md`) — Performance & memory checklist (0 FPS idle, unloaded inactive modes), Plasma 6 stability check (never crash `plasmashell`), zero broken AIEF references, and clean workspace.
