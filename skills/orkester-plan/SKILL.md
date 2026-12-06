---
name: orkester-plan
description: Planning step of the orkester pipeline. Use when research is done and the pipeline needs an executable plan, or when the user asks to "plan X" / "break this down". Transforms input + research into an STE100 task ledger of small, independently verifiable tasks that double as subagent briefs, and publishes an interactive review page with diagrams. Execution must wait for human approval of this plan.
---

# orkester-plan

Produce the plan in two forms from one source: the **task ledger** (`plan.md`, the machine-and-human working document) and the **review page** (an interactive artifact the user approves). Both are STE100 — a plan a non-native reader cannot misread is a plan a subagent cannot misexecute.

## Procedure

1. **Read `research.md`.** If open questions block task shaping, ask the user now — never plan over an unresolved ambiguity.
2. **Shape the tasks.** Split the work into tasks that are: small (one sitting for one agent), independently verifiable (each has its own proof), and as independent as possible (fewer deps → more parallelism). Prefer vertical slices that can be verified in the running app over horizontal layers that cannot.
3. **Write each task as a subagent brief** (format below). The brief must stand alone: an agent with no chat context and only this brief plus the repo must be able to do the task.
   **A task that adds or changes behavior adds the automated test that proves it, inside the same task**: an E2E flow (plus the feature-map entry) for a user-facing change, a unit test for logic, both when the change has both. The task's `Verify:` runs that new test. Tests are never a separate later task — a later task can be cut; the test inside the task cannot.
4. **Build the dependency graph.** A task depends on another only when it truly needs its output or touches the same files. Challenge every dependency once.
5. **Write `plan.md`**, apply the orkester-ste writing rules (working-document mode), and run the task checklist (below) on every task.
6. **Freeze the prompts.** For each task, write `.orkester/pipelines/<id>/prompts/<task-id>.md`: the complete, standalone prompt the subagent will receive — the task brief verbatim, plus the standing orders (the repo root; the hard rules from the agent contract, no-inline-comments named; read `.orkester/feature-map.md` before UI work; the inner dev-test-fix loop with the task's exact `Verify:` command, up to 3 attempts; the report format: files changed + last verification output). Everything the agent needs is in this one file at plan time — execution must not depend on the coordinator's context to assemble it. **Prompts carry pointers, not content**: file paths and the order to read the current state, never pasted code or line numbers — earlier waves change the repo, and embedded content rots between plan time and dispatch. A prompt file is regenerated only when its task changes in the ledger.
7. **Publish the review page** (see below), set the pipeline status to `awaiting-approval` in `.orkester/index.md`, give the user the link, and stop. The frozen prompts are part of what the approval covers.

## Task format (in plan.md)

```markdown
## T3 — Add the export button            [status: todo | in-progress | done | failed | blocked]
Depends on: T1
Files: web/src/pages/Report.tsx, web/src/api/export.ts
Goal: Add a button with the text "Export CSV" to the report page.
Steps:
1. Add the button near the filter bar.
2. Connect the button to the export endpoint from T1.
Verify: `make web-test` passes. The feature map entry "Report export" shows the downloaded file.
Out of scope: Do not change the filter bar layout.
```

Goal and Steps are STE instructions: imperative, one instruction per sentence, 20 words maximum. `Verify` is a command plus an observable fact — never "make sure it works".

**Task checklist** — reject and reshape any task that fails one:
- Can one agent finish it without asking a question?
- Does `Verify` prove it without human judgment?
- If the task adds or changes behavior: does it add the test (and feature-map entry) that proves that behavior, and does `Verify` run it?
- Would two agents doing this task and its sibling touch the same file? (If yes: add a dep or merge them.)

## The review page

Publish an interactive artifact (orkester-ste, published-page mode) so the user reviews the plan as a spec sheet, not a wall of markdown:

- **Header**: pipeline title, input restated in STE, task and dependency counts.
- **The dependency graph** as an SVG figure — tasks as nodes in execution levels, arrows one direction only. This is the diagram that always makes sense; add others (a flow of the user-facing change, a boundary diagram) only when they say something the graph cannot.
- **The tasks**, each as a card: goal, files, verify, deps. A status chip per task, wired to nothing yet (statuses live in the ledger).
- **Interactive**: clicking a node highlights its card and its dependency chain; a toggle shows the parallel execution levels ("wave 1: T1, T2 — wave 2: T3…"). No libraries, plain JS.
- Captions and all page prose are STE.

## Rules

- The ledger is the single source of truth; the review page is a view of it. When the user requests changes, edit `plan.md` first, republish the page.
- Do not start execution. Approval belongs to the user; `orkester-exec` checks for it.
