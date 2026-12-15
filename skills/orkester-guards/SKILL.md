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
3. **Write each guard as a script**, `.orkester/guards/<guard-name>.sh` — POSIX `sh`, named like the registry entry, versioned with the repo so every clone gets it. A pre-action script reads the hook JSON on stdin (`jq` when present, a `sed` fallback otherwise), exits 2 to block, and writes a message on stderr that names the registry entry. A post-edit script runs the cheap checks (typecheck, lint, formatter) on the edited file and reports failures back. The script holds the logic; everything else only calls it.
4. **Wire the scripts.** In the target repo's `.claude/settings.json` (project scope, shared via git), each hook entry is a one-line call: `sh "$CLAUDE_PROJECT_DIR/.orkester/guards/<guard-name>.sh"`. A git hook calls the same script, so one rule has one implementation.
5. **Wire the result gate.** Confirm each `verify-*` target from orkester-verify exists and fails loudly; `orkester-exec` refuses to mark a task done without it.
6. **Test every guard through its script.** Add cases to `.orkester/guards/test.sh`: commands or inputs it must block, and normal work it must let through. Feed each case to the script directly — no real commit, push, or destructive command runs to prove a guard. `test.sh` runs `test-defaults.sh` first. A guard nobody has seen fire is a hope, not a guard; a guard that blocks normal work gets routed around, so the allow cases matter as much.

## Default guards — every repo gets these

These come from orkester, not from the repo: install them on every run, whether or not research found them. A re-run checks that each one is still in place and restores what is missing. The scripts ship with this skill in `scripts/`; copy them into `.orkester/guards/` unchanged.

- **`git-read-only`** — agents do not commit or push; git is read-only for them. `scripts/git-read-only.sh`, a pre-action hook on Bash. It blocks every git write — `commit`, `push`, `pull`, `merge`, `rebase`, `reset`, `checkout`, `switch`, `restore`, `add`, `rm`, `mv`, `clean`, `stash` (except `list`/`show`), branch and tag creation or deletion, remote and config changes — through global options (`git -C dir`, `git -c k=v`), full paths, chains (`&&`, `;`, `|`), subshells, and `bash -c`. It also blocks `gh pr create`, `gh pr merge`, `gh repo sync`. Reads stay open: `status`, `diff`, `log`, `show`, `blame`, `branch`, `tag -l`. Commits, branches, and pushes belong to the user.
- **`no-ai-attribution`** — no AI attribution in any commit, including the ones the user makes with a tool that adds a trailer. `scripts/no-ai-attribution.sh`, a git `commit-msg` hook. It rejects a `Co-Authored-By:` line that names an AI tool, a "Generated with/by" line that names one, and the 🤖 marker; a human co-author passes. Install it through the repo's hook manager when there is one (husky, lefthook, pre-commit); otherwise in `.git/hooks/commit-msg`, appending a call to an existing hook instead of replacing it. Also set Claude Code's attribution off in `.claude/settings.json`: `"attribution": {"commit": "", "pr": ""}` and `"includeCoAuthoredBy": false` for older clients.

`scripts/test-defaults.sh` proves both with block and allow cases. Copy it to `.orkester/guards/` and run it after install; every case must pass.

## Typical guards to generate

- Block edits to generated code (`internal/gen/`, `*_pb.go`, lockfiles) → pre-action on Edit/Write matching those paths.
- Block raw schema edits; require the migration generator → pre-action on Edit matching schema files.
- Block `rm -rf`, force-push, and destructive DB commands outside the throwaway test DB → pre-action on Bash.
- Typecheck + lint the edited file after every edit → post-edit.
- Flag new inline comments in edited code → post-edit check that reports added comment lines back into the loop, excluding machine directives (shebangs, pragmas, `go:generate`, lint controls) and public-API doc comments. A report, not a block: comment detection has false positives (strings, URLs), so the agent judges the flag against the contract rule instead of being stopped by it.
- Block writes of secret-shaped strings (keys, tokens) → pre-action on Write/Edit content match.

## Rules

- Guards are append-only and idempotent: re-running this step never removes a guard a human added, and running it twice changes nothing.
- Every hook's block message names the guard registry entry, so the blocked agent can read why and adapt instead of retrying blind.
- Keep guards cheap: a pre-action guard that takes seconds on every tool call costs more than it protects. Expensive checks belong in the result gate.
