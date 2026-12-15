# orkester

A Claude Code plugin that automates development as much as possible: a stack-agnostic implementation of the verification-first method (skills teach the agent, the agent proves changes against the real running app, guards constrain what it may do and what may land).

```
input → research → plan (STE100, you approve it) → verify setup → guards → execute (parallel subagents) → report
```

## Installation

The repo is a single-plugin marketplace (`.claude-plugin/marketplace.json`), so it installs with the standard plugin commands. Install it per project — orkester changes how development runs, so turn it on only where you want that:

```bash
cd <your-project>
claude plugin install orkester --marketplace karurosux/orkester --scope project
```

Scopes: `--scope project` ships with the repo (`.claude/settings.json`), so teammates get it too; `--scope local` is just you, in that project only; `--scope user` turns it on for every project on your machine. Pin a version with `karurosux/orkester#v0.1.0`. The command also works as `/plugin install …` inside a session.

That is the whole install — no cloning, no setup; Claude Code fetches the repo itself.

**Working on orkester itself?** Then point `--marketplace` at your clone's directory instead (absolute, or relative starting with `./` or `../`):

```bash
claude plugin install orkester --marketplace ./orkester --scope project
```

One caveat: a marketplace name keeps its first source. If the `orkester` marketplace was already added from the local directory, installing from `karurosux/orkester` is refused (and vice versa) — run `claude plugin marketplace remove orkester`, then install from the source you want.

**Development mode** — load the clone without installing, for one session:

```bash
claude --plugin-dir ./orkester
```

After editing skill files mid-session, run `/reload-plugins`.

**After install**, the skills are namespaced under the plugin: `/orkester:orkester` (the pipeline manager), `/orkester:orkester-init`, `/orkester:orkester-plan`, and so on — type `/` in a session to see them. Start with `/orkester:orkester-init` in a repo you want to prepare.

## The skills

| Skill | What it does |
|---|---|
| `orkester` | The pipeline manager. Registers, tracks, and resumes pipelines; triggers every step; can run any step alone. |
| `orkester-init` | Prepares a repo, once: stack profile, `.orkester/` state, agent contract (AGENTS.md), baseline harness + guards, git strategy. |
| `orkester-research` | Turns input into grounded findings (`research.md`): what exists, what the change touches, what is unknown. |
| `orkester-plan` | Explains how the change will be done, then turns that into an STE100 task ledger of small, independently verifiable, named tasks that double as subagent briefs, plus an interactive review page with a dependency-graph diagram. Execution waits for your approval. |
| `orkester-verify` | Detects the stack and generates the best verification harness per surface (Playwright for web, Maestro/XCUITest/Espresso for mobile, pexpect for CLI, …) and the feature map. |
| `orkester-guards` | Generates pre-action guards (PreToolUse hooks), post-edit guards (PostToolUse checks), and the result gate, from a human-readable guard registry. |
| `orkester-exec` | Coordinates execution: parallel subagent waves along the dependency graph, verification of every task by the coordinator, ledger kept current. |
| `orkester-ste` | ASD-STE100 writing rules for all working documents, and interactive spec-sheet artifacts with diagrams for published explanations. |

## State

Everything lives in `.orkester/` in the target repo — files, not chat state, so pipelines are resumable and auditable:

```
.orkester/
  index.md                  # pipeline registry
  project.md                # stack profile: surfaces, commands, conventions, git strategy
  pipelines/<id>/           # research.md, plan.md (ledger), prompts/<task>.md (frozen), report.md
  feature-map.md            # repo-wide
  guards.md                 # repo-wide guard registry
  guards/                   # one script per guard + test.sh
docs/decisions/             # decision records (STE): every call you make, kept where humans read
```

`.orkester/` is machine state; `docs/decisions/` is knowledge that outlives pipelines. Each decision you make — a plan change, a stuck alternative, an overridden default — becomes a short record (context, decision, reason, effect) that research reads as a constraint, so nothing gets re-litigated.

## Principles

- Verification over prompting: nothing is done until its verify command passes against the real app.
- Tests grow with the code: a task that adds behavior adds the automated test (E2E and/or unit) that proves it, in the same task.
- The plan is the contract: STE100 so neither a human reviewer nor a subagent can misread it; one mandatory human gate before execution.
- Guards are enforced by hooks, not by prompts. Each guard is a script in `.orkester/guards/` with its own block and allow test cases; hooks only call it. Two ship by default in every prepared repo, installed by init without asking: agents cannot commit or push — every git write (commit, push, branch, merge, rebase, reset, stash, anything forced) is blocked, so git is read-only for them; and commits carry no AI-attribution lines (Claude Code's attribution setting off plus a git `commit-msg` hook). You branch, commit, and push; each pipeline report gives you a suggested commit per task.
- No inline comments: a comment that drifts from the code is false context that misleads the next agent. The code says it; the only allowed comments are constraints the code cannot show, machine directives, and required public-API docs.
- One task, one subagent, one self-contained brief; parallel where the dependency graph allows. Fix rounds reuse the same agent — one agent per task, never an agent swarm.
- Prompts are frozen at plan time: each task's complete subagent prompt is a file, approved with the plan and dispatched verbatim — execution never depends on the coordinator's in-the-moment context to assemble instructions.
- Dev-test-fix is automated at two levels: each subagent iterates against its verify command (up to 3 attempts), and the coordinator grants up to 2 more rounds — failures stop only their own dependency chain.
- You touch a pipeline three times: give the input, approve the plan, read the report. Nothing in between waits on you.
- The golden rule: everything that asks you for a decision — approvals, stuck alternatives, confirmations — is written in STE100, so you never have to decode a question before answering it.
