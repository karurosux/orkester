---
name: orkester-guards
description: Guard-generation step of the orkester pipeline. Use when a repo needs constraints on what an agent may do (pre-action guards) and what may land (post-edit and result guards), or when a plan introduces files or invariants that need protection. Generates Claude Code hooks in settings.json plus the guard registry.
---

# orkester-guards

Constrain the agents. Guards are enforced by the harness, not by prompts: a rule an agent can forget is not a guard. Three layers:

| Layer | Mechanism | Fires |
|---|---|---|
| Pre-action | `PreToolUse` hook | before a tool call — can block it |
| Post-edit | `PostToolUse` hook | after an edit — runs checks, reports failures into the loop |
| Result | the `verify-*` targets | before a task is marked done — the final gate |

## Procedure

1. **Collect the invariants.** From research, the plan, and the repo: generated directories that must never be hand-edited, schema changes that must go through migrations, files only one pipeline may touch at a time, secrets that must never be written, commands that must never run (`--force` pushes, destructive migrations on a real DB).
2. **Write the guard registry** `.orkester/guards.md`: one guard per entry — what it protects, the layer, the exact rule, in STE. This is the human-readable source of truth; hooks implement it.
3. **Generate the hooks** in the target repo's `.claude/settings.json` (project scope, shared via git). Pre-action guards match the tool and block with a message that names the registry entry. Post-edit guards run the cheap checks (typecheck, lint, formatter) on the edited file and feed failures back.
4. **Wire the result gate.** Confirm each `verify-*` target from orkester-verify exists and fails loudly; `orkester-exec` refuses to mark a task done without it.
5. **Test one guard of each layer** by triggering it deliberately. A guard nobody has seen fire is a hope, not a guard.

## Typical guards to generate

- Block edits to generated code (`internal/gen/`, `*_pb.go`, lockfiles) → pre-action on Edit/Write matching those paths.
- Block raw schema edits; require the migration generator → pre-action on Edit matching schema files.
- Block `rm -rf`, force-push, and destructive DB commands outside the throwaway test DB → pre-action on Bash.
- Typecheck + lint the edited file after every edit → post-edit.
- Block writes of secret-shaped strings (keys, tokens) → pre-action on Write/Edit content match.

## Rules

- Guards are append-only and idempotent: re-running this step never removes a guard a human added, and running it twice changes nothing.
- Every hook's block message names the guard registry entry, so the blocked agent can read why and adapt instead of retrying blind.
- Keep guards cheap: a pre-action guard that takes seconds on every tool call costs more than it protects. Expensive checks belong in the result gate.
