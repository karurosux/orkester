---
name: orkester-research
description: Research step of the orkester pipeline. Use when a pipeline needs its input turned into grounded findings — what exists in the codebase, what the change touches, what is unknown — or when the user asks to "research X" before planning. Writes .orkester/pipelines/<id>/research.md for orkester-plan to consume.
---

# orkester-research

Turn the pipeline's input into findings a planner can trust. The output is `research.md`: facts about the codebase and the problem, not opinions about the solution.

## Procedure

1. **Restate the input** in 1–3 STE sentences at the top of the file. If the input is ambiguous, list each reading and pick one; flag the choice for the user in chat.
2. **Explore the codebase.** Use the Explore agent for broad sweeps (where does X live, what patterns exist); read the load-bearing files yourself. Collect: entry points, the files the change will touch, existing conventions the change must follow, tests and harnesses that already cover the area.
3. **Research outside** only when the codebase cannot answer: library APIs, protocol details, platform constraints. Prefer official docs. Record the source URL next to each external fact.
4. **Name the unknowns.** Anything the plan will have to decide without evidence goes in an "Open questions" list. An empty list is suspicious — look again.
5. **Write `research.md`** (structure below) and update the pipeline's status in `.orkester/index.md`.

## research.md structure

Apply the orkester-ste writing rules (working-document mode — rules only, no artifact):

1. **The input** — the restated request.
2. **What exists** — current behavior and the files that make it, as `path:line` references.
3. **What the change touches** — files, surfaces (web/mobile/CLI/API), data.
4. **Constraints** — conventions, invariants, guards, and past decision records (`docs/decisions/`) the plan must respect. A plan that contradicts a decision record must say so and ask; it must not silently re-decide.
5. **External facts** — with sources.
6. **Open questions** — decisions that need the user or a spike.

## Rules

- Facts only. No task lists, no solution design — that is orkester-plan's job. One exception: when research reveals the input is already satisfied or impossible, say so and stop the pipeline.
- Every claim about the codebase carries a `path:line` reference. Never invent file paths or behavior from memory.
- Keep it short enough to review in two minutes. Depth goes into references, not prose.
