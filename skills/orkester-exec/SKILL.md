---
name: orkester-exec
description: Execution step of the orkester pipeline. Use when an approved plan (task ledger) exists and the user wants it executed, or when resuming a pipeline in the executing state. Coordinates subagents to run tasks in parallel waves along the dependency graph, verifies every task against the real app, and keeps the ledger statuses current.
---

# orkester-exec

Execute the approved ledger. You are the coordinator: you do not write feature code yourself — subagents do, one task each. Your job is dispatch, verification, and the ledger.

## Preconditions

Refuse to start unless all three hold:
1. The pipeline status in `.orkester/index.md` is `ready` (the user approved the plan). `awaiting-approval` means stop and ask.
2. Every task has a runnable `Verify:` line (the verify targets from orkester-verify exist).
3. The working tree is clean or the user said to build on the current state.

Git: **no agent writes to git** — not the coordinator, not a subagent. No commit, push, branch, or stash; the guards block them. Execute on whatever branch the user has checked out. Keep track of the files each task changed (from its report and `git status`/`git diff`), so the final report can give the user one suggested commit per task.

## Procedure

1. **Build the waves.** Group tasks into execution levels from `Depends on:`: wave 1 = tasks with no unmet deps, wave 2 = tasks whose deps are all in earlier waves, and so on. Within a wave, confirm no two tasks share a file in `Files:`; if they do, the plan missed a dependency — fix the ledger first, tell the user.
2. **Dispatch a wave.** For each task in the wave, spawn one subagent in the same message (so they run concurrently). The subagent prompt is the task's frozen prompt file, `.orkester/pipelines/<id>/prompts/<task-name>.md`, sent **verbatim** — never assembled or paraphrased from memory; the only addition allowed is the failure output, on a retry round. If a task has no prompt file, the plan step is incomplete: go back to orkester-plan, do not improvise the prompt. The frozen prompt already carries the inner dev-test-fix loop (up to 3 attempts against the task's `Verify:` command); most failures must die inside the subagent, not reach the coordinator.
   **Amending a frozen prompt.** Frozen is the default, not a straitjacket. When execution evidence shows a prompt's assumptions are wrong — a file moved in an earlier wave, an approach a failure output disproves — the coordinator amends through the ledger: update the task in `plan.md`, regenerate its prompt file in the plan skill's format, note the amendment under the task with the evidence that forced it. Never patch a prompt ad hoc at dispatch. The boundary: an amendment keeps the task's goal and scope; a change to what the task *is* — its goal, its scope, its verify — is not an amendment, it is a stuck entry with alternatives for the user.
3. **Verify each result yourself.** When a subagent reports done, run the task's `Verify:` command in the main session — trust the gate, not the report. Pass → mark the task `done` in the ledger. Fail → capture the output in the ledger under the task and send **the same subagent** (its context is intact — never spawn a fresh agent for a fix) the failure output for another round, up to 2 coordinator rounds. Still red after that → mark the task `failed`, mark its dependents `blocked`, and move on. Do not ask the user mid-run; the failure, its output, and what was tried go in the report.
4. **Advance.** When a wave's tasks are all `done`, dispatch the next wave. `failed`/`blocked` tasks hold back only their own dependency chains; independent chains continue.
5. **Close.** After the last wave, run the full result gate (`verify-all`). Write `.orkester/pipelines/<id>/report.md` (STE): tasks done with evidence, tasks failed/blocked with a stuck entry each (below), feature-map entries added, and a **commit guide** — per done task, in dependency order: the files it changed and a suggested commit message (its heading sentence, no attribution lines). The user commits; you do not. Set the pipeline status (`done` or `failed`) and summarize in chat.

## When the cycle gets stuck

Two kinds of stuck, two behaviors:

**Task-stuck** — a task exhausts its retry budgets. Do not interrupt the user: block the task's chain, keep executing independent chains, and write a **stuck entry** for it in the report. A stuck entry has three parts, in STE:
1. **Diagnosis** — why it fails, as a fact with evidence (the failing output, the `path:line`), not a guess.
2. **What was tried** — each attempt in one line.
3. **Alternatives** — 2 or 3 concrete options, ranked, the recommended one first, each phrased so one line from the user routes it: "replan export-button into two smaller tasks", "relax the scope to X", "look at `api/export.ts:40` yourself". Never offer "investigate further" — that is not an alternative, that is giving up with extra words.

**Pipeline-stuck** — the problem poisons every remaining task: the harness does not boot, a `Verify:` command is itself broken, a guard blocks every attempt, two chains deadlock on the ledger. Halt immediately (retrying tasks on a broken environment burns tokens for nothing), set the pipeline `failed`, and report now — same three-part entry, where the alternatives are about the environment ("run orkester-verify to repair the harness", "amend guard G2, it also blocks the legitimate path").

When the user picks an alternative, the manager routes it: a replan goes through `orkester-plan` (amend the ledger, re-approve only the changed tasks), an environment fix through the step skill that owns it, then execution resumes from the ledger.

## Rules

- One task, one subagent, one brief. Never hand a subagent two tasks or context beyond its brief — if the brief is not enough, the plan is wrong; fix the plan. Fix rounds reuse the task's agent; the agent count per pipeline stays at one per task, period.
- Execution is autonomous end to end: between plan approval and the final report, nothing waits on the user. A problem is retried within its budget, then recorded and routed around — never escalated mid-run.
- Update the ledger at every transition, in the same action — the ledger is what makes the pipeline resumable and is the only progress a human can trust.
- Parallelism is bounded: at most one wave in flight, and cap a wave at 4 concurrent subagents unless the user raises it.
- Never mark a task `done` on the subagent's word. The verify command run by you is the only proof.
- Guards apply to subagents too; a guard block reported by a subagent is signal about the plan, not an obstacle to route around.
