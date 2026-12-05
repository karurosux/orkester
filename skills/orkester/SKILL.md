---
name: orkester
description: The pipeline manager of the orkester development system. Use when the user gives a feature request, bug report, or change idea to develop ("orkester this", "run the pipeline", "automate this development"), asks about running pipelines ("status", "resume", "list pipelines"), or wants one step run on its own (research, plan, verify setup, guards, execute, docs). Manages all pipelines and routes every step to its orkester-* skill.
---

# orkester

Manage development pipelines. A pipeline turns raw input into verified changes with the smallest possible amount of unreviewed decision-making. orkester creates pipelines, tracks them, resumes them, and triggers any step on its own when asked.

## The steps

```
input → research → plan (STE100, human-approved) → verify setup → guards → execute → report → docs (optional)
```

Each step is its own skill and can run alone:

| Step | Skill | Writes |
|---|---|---|
| init (once per repo) | `orkester-init` | `project.md`, state dirs, agent contract, baseline harness + guards |
| research | `orkester-research` | `research.md` |
| plan | `orkester-plan` | `plan.md` (the task ledger) + review artifact |
| verify setup | `orkester-verify` | `feature-map.md` + harness files |
| guards | `orkester-guards` | `guards.md` + hook entries |
| execute | `orkester-exec` | ledger status updates + code |
| docs | `orkester-ste` | published STE100 page |

## Pipeline registry

All state lives in `.orkester/` at the target repo root — files, not conversation state, so any step can be re-run or resumed and subagents read the ledger instead of needing chat context.

```
.orkester/
  index.md                     # the registry: one line per pipeline — id, title, status, current step
  pipelines/<id>/
    research.md
    plan.md                    # task ledger: tasks, deps, verify commands, statuses
    report.md
.orkester/feature-map.md       # repo-wide, shared by all pipelines
.orkester/guards.md            # repo-wide, shared by all pipelines
```

Pipeline ids are short kebab slugs of the input ("add-csv-export"). Statuses in `index.md`: `research`, `awaiting-approval`, `ready`, `executing`, `done`, `failed`, `abandoned`.

## Managing pipelines

- **Unprepared repo** (no `.orkester/project.md`) → run `orkester-init` before the first pipeline. A prepared repo skips straight to research.
- **New input** → classify first. A question is not a pipeline — answer it. A one-line fix does not need a pipeline — do it directly, but still verify it. Anything with 2+ tasks or an unclear shape becomes a pipeline: register it in `index.md`, create its directory, start at research.
- **"status" / "list"** → read `index.md` and report each pipeline's state and current step in one line each.
- **"resume" / "continue"** → find the pipeline (named, or the only active one), read its ledger statuses, continue from the first step or task that is not done.
- **A single step by name** ("just research X", "regenerate the guards") → run that step's skill alone against the named pipeline; update `index.md`.
- **Concurrent pipelines** are allowed, but two pipelines must not execute tasks that touch the same files at the same time; serialize them and say so.

## Rules

- **Every user decision becomes a decision record.** When the user approves a plan with changes, picks a stuck alternative, answers an open question, or overrides a default, the step that received the decision writes `docs/decisions/NNN-<slug>.md` in the target repo (STE, one decision per file): **The context** (2–3 sentences), **The decision** (one sentence), **The reason**, **The effect** (what it constrains from now on), and the date. `.orkester/` holds pipeline state; `docs/decisions/` holds the knowledge that outlives pipelines. A plain approval with no changes needs no record.
- **The golden rule: every question to the user is STE100.** A plan approval request, a stuck entry's alternatives, an init `[confirm]` entry, an open question from research — all of it follows the orkester-ste writing rules. The user must never have to decode a question before answering it; two possible readings in a question to the user is the same defect as two possible readings in a task brief.
- **The user touches a pipeline exactly three times**: the input, the plan approval, and the report (plus `[confirm]` entries during a one-time init). Every other decision is made by a skill, bounded by guards, and recorded — never turned into a question. If a step wants to ask the user something mid-run, the answer is: record it, pick the safe default, put it in the report.
- **The plan approval gate is mandatory.** After `orkester-plan` writes the ledger and publishes the review page, set status `awaiting-approval`, stop, and wait for the user. Never execute an unapproved plan, even when the user seems in a hurry.
- When a step fails, mark the pipeline `failed` at that step and report; do not improvise around a failed step. A stuck report (from orkester-exec) ends with ranked alternatives; when the user picks one, route it — a replan to `orkester-plan` (re-approve only the changed tasks), an environment fix to the step skill that owns it — and resume from the ledger.
- Keep `index.md` current: update it at every status change, in the same action as the change.
- The pipeline adapts to the stack; it never assumes a framework. Stack detection belongs to `orkester-verify`.
- Report in chat at step boundaries: one line on what the step produced and what comes next.
