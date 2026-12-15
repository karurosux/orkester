---
name: orkester-plan
description: Planning step of the orkester pipeline. Use when research is done and the pipeline needs an executable plan, or when the user asks to "plan X" / "break this down". Explains how the change will be done, then turns that explanation into an STE100 task ledger of small, independently verifiable, named tasks that double as subagent briefs, and publishes an interactive review page with diagrams. Execution must wait for human approval of this plan.
---

# orkester-plan

Produce the plan in two forms from one source: the **task ledger** (`plan.md`, the machine-and-human working document) and the **review page** (an interactive artifact the user approves). Both are STE100 — a plan a non-native reader cannot misread is a plan a subagent cannot misexecute.

## Procedure

1. **Read `research.md`.** If open questions block task shaping, ask the user now — never plan over an unresolved ambiguity.
2. **Write the approach first, before any task.** Explain the change as you would to a colleague who did not read the research: what is wrong or missing today, what will be different when the work is done, and how the change works — which parts of the system it touches, how data or control moves through them, and where the new code lives. Name the design choices and the alternatives you rejected, with the reason. Say in which order the work happens and why that order. Name the risks and how the plan contains them. The tasks come from this explanation; if you cannot write it, you are not ready to split tasks.
   **Specific, never generic.** Every sentence names something in this repo or this change: a file, a module, a table, a screen, a behavior. A sentence that could appear unchanged in another plan ("add tests", "follow the conventions", "handle errors") says nothing — delete it or make it concrete ("the import rejects a row with an empty email and reports the row number"). Plans differ because changes differ: the approach follows the shape of the work, not a fixed list of headings.
3. **Shape the tasks.** Split the work into tasks that are: small (one sitting for one agent), independently verifiable (each has its own proof), and as independent as possible (fewer deps → more parallelism). Prefer vertical slices that can be verified in the running app over horizontal layers that cannot.
   **Name each task by what it does**, as a short kebab slug (`export-endpoint`, `export-button`, `retry-failed-uploads`) — never `T1`, `T2`. The name is the task's id everywhere: dependencies, prompt files, waves, the review page, the report. A reader must know what a task is from its name alone.
4. **Write each task as a subagent brief** (format below). The brief must stand alone: an agent with no chat context and only this brief plus the repo must be able to do the task. It explains the change — what to build, how it fits with the rest, and why this way — not only a list of steps.
   **A task that adds or changes behavior adds the automated test that proves it, inside the same task**: an E2E flow (plus the feature-map entry) for a user-facing change, a unit test for logic, both when the change has both. The task names the behavior the test proves, and its `Verify:` runs that new test. Tests are never a separate later task — a later task can be cut; the test inside the task cannot.
5. **Build the dependency graph.** A task depends on another only when it truly needs its output or touches the same files. Challenge every dependency once.
6. **Write `plan.md`** — the approach, then the tasks — apply the orkester-ste writing rules (working-document mode), and run the task checklist (below) on every task.
7. **Freeze the prompts.** For each task, write `.orkester/pipelines/<id>/prompts/<task-name>.md`: the complete, standalone prompt the subagent will receive — the task brief verbatim, the approach section of the plan (so the agent knows where its task fits), plus the standing orders (the repo root; the hard rules from the agent contract, no-inline-comments named; read `.orkester/feature-map.md` before UI work; the inner dev-test-fix loop with the task's exact `Verify:` command, up to 3 attempts; the report format: files changed + last verification output). Everything the agent needs is in this one file at plan time — execution must not depend on the coordinator's context to assemble it. **Prompts carry pointers, not content**: file paths and the order to read the current state, never pasted code or line numbers — earlier waves change the repo, and embedded content rots between plan time and dispatch. A prompt file is regenerated only when its task changes in the ledger.
8. **Publish the review page** (see below), set the pipeline status to `awaiting-approval` in `.orkester/index.md`, give the user the link, and stop. The frozen prompts are part of what the approval covers.

## Task format (in plan.md)

```markdown
## export-button — Add an "Export CSV" button to the report page      [status: todo | in-progress | done | failed | blocked]
Depends on: export-endpoint
Files: web/src/pages/Report.tsx, web/src/api/export.ts

The report page has no way to take its data out. This task adds an "Export CSV" button next to the filter bar.
The button sends the current filters to the export endpoint, so the file contains the rows the user sees.
The browser downloads the response as a file. The page does not build the CSV itself, because the endpoint already streams it.
The new E2E flow "Report export" applies a filter, clicks the button, and checks that the file contains only the filtered rows.

Verify: `make verify-web` passes, with the flow "Report export" in the run.
Out of scope: Do not change the filter bar layout.
```

The heading is the task name plus one sentence that says what the task does. The body is a short explanation in STE: what changes, how it works, how it connects to the other tasks, and why this way. Add numbered steps only when the order matters and the explanation does not make it clear. `Verify` is a command plus an observable fact — never "make sure it works".

**Task checklist** — an internal check, not a template to fill. Reject and reshape any task that fails one:
- Does the name alone tell a reader what the task does?
- Does the body explain how the change works, not only what to touch?
- Can one agent finish it without asking a question?
- Does `Verify` prove it without human judgment?
- If the task adds or changes behavior: does it add the test (and feature-map entry) that proves that behavior, and does `Verify` run it?
- Would two agents doing this task and its sibling touch the same file? (If yes: add a dep or merge them.)

## The review page

Publish an interactive artifact (orkester-ste, published-page mode) so the user reviews the plan as an explanation, not a wall of markdown or a grid of identical cards:

- **Header**: pipeline title and the input restated in STE.
- **The approach**, first and most prominent: the explanation from step 2. The user approves *how* the work will be done; the tasks follow from it. Add a figure of the change itself (the flow it adds, the components it connects, before and after) when it shows the mechanism faster than prose.
- **The dependency graph** as an SVG figure — tasks as nodes labeled with their names, in execution levels, arrows one direction only.
- **The tasks**, each as a card: the heading sentence, the explanation, files, verify, deps by name. A status chip per task, wired to nothing yet (statuses live in the ledger).
- **Interactive**: clicking a node highlights its card and its dependency chain; a toggle shows the parallel execution levels ("wave 1: export-endpoint, csv-formatter — wave 2: export-button…"). No libraries, plain JS.
- Captions and all page prose are STE.

## Rules

- The ledger is the single source of truth; the review page is a view of it. When the user requests changes, edit `plan.md` first, republish the page.
- Do not start execution. Approval belongs to the user; `orkester-exec` checks for it.
