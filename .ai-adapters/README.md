# AI Adapter Configurations — Widget (AIEF L3)

Tool-specific entry points that connect AI assistants to the single source of truth in `AGENTS.md`.

## Active Adapters
- **Antigravity / Claude Code / Codex / OpenCode:** Native support via root `AGENTS.md`.
- **Cursor:** Active at `.cursor/rules/aief.mdc`.
- **GitHub Copilot:** Active at `.github/copilot-instructions.md`.

## Validation
Run `python3 scripts/aief.py doctor` and `python3 scripts/aief.py validate refs` after editing AIEF files to confirm all references remain consistent.
