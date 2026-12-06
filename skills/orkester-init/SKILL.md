---
name: orkester-init
description: Prepare a project for the orkester pipeline, once per repo. Use the first time orkester runs in a repo, or when the user says "prepare this project for orkester" / "orkester init". Onboards the codebase, creates .orkester/ state, writes the stack profile and agent contract, and baselines the verification harness and guards. Idempotent and append-only — safe to re-run on a repo that is partly prepared.
---

# orkester-init

Make a repo ready for pipelines. After init, any pipeline can start from a known-good baseline: the stack is profiled, the harness boots, the guards fire, and the agent contract is in place. Run once per repo; re-running fills gaps and changes nothing that exists.

## Procedure

1. **Detect what exists.** Look for `.orkester/`, an existing harness (Playwright/Maestro/test targets), hooks in `.claude/settings.json`, and an `AGENTS.md`/`CLAUDE.md`. Report what init will add and what it will keep.
2. **Onboard the codebase.** Sweep the repo (Explore agent for breadth): languages and frameworks, how to build, run, and test each surface, the directory layout, the conventions (naming, state management, error handling), generated or forbidden directories, and the user-facing inventory — routes/pages, screens, CLI commands, API endpoints, each with its `path:line` — which feeds the feature map in step 5. You are learning the repo, not judging it.
3. **Write the stack profile** `.orkester/project.md` (STE, working-document mode): the surfaces, the exact build/run/test commands per surface, the conventions a task must follow, the forbidden paths. This is what lets research and plan skip re-detection on every pipeline.
4. **Create the state**: `.orkester/index.md` (empty registry with the status legend), `.orkester/pipelines/`, and `docs/decisions/` with a one-paragraph `README.md` explaining what a decision record is. If the repo already keeps ADRs somewhere (`docs/adr/`, `docs/decisions/`), use that folder and its numbering instead of creating a parallel one — record its location in `project.md`.
5. **Baseline verification.** Invoke `orkester-verify`: harness per surface, smoke tests green, and `.orkester/feature-map.md` filled from the project — verify derives real entries from the routes, screens, commands, and endpoints found in step 2 (via `project.md`), so the map is populated on day one, not a stub. Review its `[confirm]` entries with the user before closing init.
6. **Baseline guards.** Invoke `orkester-guards`: the invariants found in step 2 (generated dirs, schema rules, destructive commands) become hooks plus the registry.
7. **Write the agent contract.** Add an "orkester" section to `AGENTS.md` (create it if absent; create a `CLAUDE.md` that imports it if absent): the pipeline in one line, where `.orkester/` state lives, the verify commands from the stack profile, the hard rules from the guard registry, and the golden rule — make sure a change passes its verify command before you call it done. Include the comment rule: **do not write inline comments** — a comment that drifts from the code becomes false context that misleads the next agent; the code must say it, and names do the explaining. Allowed comments, only: a constraint the code cannot show, machine directives (pragmas, `go:generate`, lint controls), and the doc comments the ecosystem requires on public API. Never comments that narrate what the next line does, mark what changed, or attribute who wrote it. Append-only: never rewrite a human's existing sections.
8. **Prove the baseline.** Run `verify-all`. Init is not done until it passes — a red baseline poisons every future pipeline. If the repo's existing tests already fail, report the failures and ask whether to fix them first or baseline around them (record the exclusions in `project.md`).

## Git strategy

Record in `project.md` (defaults; the user can override): each pipeline executes on its own branch named `orkester/<pipeline-id>`; one commit per completed task, message = the task's goal line, **with no co-author or attribution lines**; push and merge are the user's call — agents never run them (the default guards from orkester-guards block git writes outside this flow). If the repo is not a git repo, say so and offer `git init` — pipelines on an un-versioned repo lose their rollback safety.

## Rules

- Idempotent, append-only, like every orkester generator: re-running never overwrites hand-edited content.
- Never reformat or "clean up" the repo during init. Init observes and adds; it does not refactor.
- Keep `project.md` short enough to read in two minutes — it is loaded context for every future pipeline, so every sentence costs tokens forever.
