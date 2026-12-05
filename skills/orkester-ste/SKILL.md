---
name: orkester-ste
description: Write any document in ASD-STE100 Simplified Technical English, and publish explanations as interactive spec-sheet HTML artifacts with diagrams where they help. Used by every orkester skill for working documents (plans, research, feature map, reports — writing rules only) and directly for published pages ("explain X in STE", "make a spec sheet", pipeline docs). Diagrams and one interactive model are included when the topic warrants them, not by default.
---

# orkester-ste

Two modes. **Working-document mode**: another orkester skill sends you here for a repo file (`plan.md`, `research.md`, the feature map, a report, a decision record in `docs/decisions/`) — apply only the writing rules; no artifact, no figures. Every document orkester writes is STE — no exceptions. **Published-page mode**: a human will read the result — full document structure, figures, interactivity, published as an artifact.

**The golden rule of the process: every question to the user is STE.** Approval requests, stuck alternatives, `[confirm]` entries, open questions — the writing rules below apply to all of them, in chat as much as in files. State the decision, the options, and the recommendation; one question per sentence.

## STE writing rules (both modes)

STE exists so a reader with limited English — or an agent with no context — cannot misread a sentence. One word, one meaning, one thought per sentence.

**Sentences**
- Descriptive sentences: 25 words maximum. Instructions: 20 words maximum.
- One instruction per sentence, in the imperative: "Remove the cover." — never "The cover should be removed."
- One topic per paragraph; 6 sentences maximum per paragraph.
- Active voice with an explicit agent: "The application calculates the grade", not "the grade is calculated".
- Simple tenses only. No -ing forms as verbs, no perfect tenses, no "would".

**Vocabulary**
- One meaning per word; prefer approved STE general words. Swaps: commence→start, approximately→about, utilize→use, verify→make sure, perform→do, obtain→get, prior to→before.
- Not approved, commonly slipped in: automatically ("The application calculates X. A person does not do the calculation."), ensure (→ make sure), via, enable, allow (→ can / lets), appropriate, relevant.
- Always use articles: "the technician", "a report".
- Noun clusters: 3 words maximum.

**Technical Names and Technical Verbs**
- Domain terms outside the dictionary (API, ledger, Playwright, pipeline…) are legal as Technical Names/Verbs *when defined*. Collect every such term while writing; in published-page mode, define each in the final dictionary section. Do not paraphrase domain terms into vagueness.

**Final check:** read each sentence as a non-native speaker. Two possible readings → rewrite.

## Published-page mode

Section skeleton (renumber; omit what the topic lacks):
1. **Description** — what it is, 2–4 sentences; output categories as chips.
2. **The users** — who operates it, by role.
3. **The procedure** — numbered steps, one instruction per step; a flow figure after, if the procedure has states or a gate.
4. **The rules / the calculation** — the rule system in STE prose; a to-scale figure; the interactive model if warranted.
5. **The output** — what it produces, who sees it; a boundary diagram when access control matters.
6. **The limits** — quantitative limits as a table, `tabular-nums`.
7. **The project dictionary** — Term | Category | Definition (definitions are STE sentences).

Header: title, STE subtitle, mono meta row (`Spec ASD-STE100` · date). No compliance-percentage claims.

**Figures — when they make sense, and only then.** A figure earns its place when it shows a mechanism prose says slowly: a path, a gate, a boundary, a one-way flow, relative weights. If a sentence says it faster, write the sentence. Mechanics: hand-authored inline SVG, `viewBox`-sized, `currentColor` strokes so themes work, one accent hue for the element carrying the point, arrowheads via `<defs><marker>`, labels 9–12px, `role="img"` + `aria-label`, STE `<figcaption>` stating the figure's one claim. Wide figures: `min-width` inside an `overflow-x:auto` wrapper.

**The interactive model — at most one, and only for a rule system worth exploring** (a calculation, thresholds, a state machine, a dependency graph): controls (sliders, inputs, clickable nodes) → a live result (the output value, which rule fired, the highlighted chain). Real rules in plain JS, no libraries. If simplified: the caption says "This model shows the rules. It is not the production engine." Every control gets a stable `id` and a `<label>`.

Publish per the artifact page contract (call the artifact `guide` before the first publish of a session; theme tokens, phone width). Keep one CSS token system per page; re-skin the accent to the subject.
