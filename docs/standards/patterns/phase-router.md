# Pattern: Phase Router

> Automatically route tasks to the correct workflow phase based on task type.

## Task Type Recognition

| Task Type | Signals | Phase Path |
|-----------|---------|------------|
| New module / mode / feature | "add", "create", "implement", "feat", "nuevo modo", "muñeco" | proposal → design → implement → review |
| Bug fix | "fix", "resolve", "bug", "arregla", "crash", "fuga" | implement → review |
| Refactor / Perf | "refactor", "optimize", "ram", "cpu", "gpu", "fps", "idle" | design → implement → review |
| Docs / Config | "document", "explain", "config" | implement → review |
| Query | "show", "list", "explain" | direct answer (no phases) |

## Skip Conditions

| Phase | Skip When |
|-------|-----------|
| proposal | Change is clearly scoped and small |
| design | Non-architectural change; ≤ 2 files affected |
| review | Pure docs or config change |

## How to Use

Reference this pattern in your `AGENTS.md` under the auto-behavior section.
The AI assistant will apply the routing logic automatically.
