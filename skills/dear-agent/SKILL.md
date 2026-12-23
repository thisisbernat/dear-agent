---
name: dear-agent
description: Writing documents for agents. Use when creating or editing skills, AGENTS.md, CLAUDE.md, documents they point to, or other .md files (except README.md, CONTRIBUTING.md and similar community files, documentation-site pages, machine-generated files like changelogs, or files declared for humans).
---

Reference for writing any document an agent consumes: a skill, an `AGENTS.md` / `CLAUDE.md`, a document reached by a pointer, or any `.md` file by default. Treat `.md` files as addressed exclusively to agents: human-only prose spends context and attention without changing agent behaviour, so prune anything that is not useful to an agent. Leave out of this the files people read, even when an agent document points to them, since pruning them takes away what their readers came for:

- `README.md` and community files (`CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, issue and pull request templates)
- pages of a documentation site
- machine-generated files, such as a changelog
- any file that declares a human or shared audience, or that the user says is for people

The same levers make each one predictable, since the agent takes the same _process_ every run rather than producing the same output.

When the document you're writing is a skill, read [`SKILL-MECHANICS.md`](SKILL-MECHANICS.md) for frontmatter and layout limits, invocation choice, and router skills. When the skill ships scripts, also read "Advanced: Skills with executable code" in Anthropic's [skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices).

A new document, or an edit that adds, removes, or restructures a section, is done when every section below has been held against the document, and the reply that hands it over lists each section by its heading with what it changed, or "nothing". The list is the check's output: a check that leaves no trace is the first casualty of premature completion, and the list lets the user see it ran. A smaller edit is done when the changed lines have been held against the sections that bear on them, with no list: a full report on a one-line change costs more than it catches. When a rule was seen skipped, a line is in dispute, the model it runs on changed, or the document is shared with a team or guards a fragile operation, read [`EVALUATION.md`](EVALUATION.md) and take the cheapest level that settles it.

## Context pointers

A **context pointer** is a reference held in the agent's context that names some out-of-context material and encodes the condition for reaching it. A skill's description is one; a line in `AGENTS.md` naming a document is the same object. The pointer's _wording_, not the body behind it, decides when the agent reaches the material, and how reliably. A must-have target behind a weakly worded pointer is a variance bug: sharpen the wording first, and inline the material only if sharpening fails.

A pointer does two jobs: state what the material does, and when to use it: the **branches** that should trigger reaching it (a branch is a distinct case the document handles, so different runs take different paths through it). Every word of an always-loaded pointer costs on every turn, so it earns even harder pruning than the body:

- **Front-load the leading word** (defined under "Leading words"): the pointer is where it does its triggering work.
- **Be specific and include key terms**: the distinct words a user would actually type for each branch (".xlsx", "spreadsheet"). A paraphrase of a term already there is one branch written twice; collapse it.
- **Cut identity the body already carries.**

A description before and after: "Helps with spreadsheets." → "Analyzes Excel spreadsheets, builds pivot tables and generates charts. Use for .xlsx files or tabular data."

A document's filename (and a skill's `name`) is a pointer of its own: it is what an agent sees in a directory listing, what sits inside every link, and what the human recalls under cognitive load. When an edit shifts a document's scope, check whether its name still fits what it covers; if not, propose a rename and list the references to update rather than renaming unasked, since callers outside the workspace can break.

## The two loads

Every document and pointer you add spends one of two budgets:

- **Context load** is the cost of always-loaded material on the agent's window: an `AGENTS.md` line, a skill description, anything sitting in context every turn, spending tokens and attention whether or not it triggers.
- **Cognitive load** is the cost on the human: which documents exist and when to reach for each. The human is the index. Not a cost to minimise: it is the price of human agency; spend it where human judgement matters, remove it where it does not.

Material reached only through a pointer escapes context load at the price of the pointer's own line; material with no pointer at all rides entirely on cognitive load.

## Information hierarchy

A document is built from two content types: **steps** (the ordered actions the agent performs; a run of them is a **workflow**) and **reference** (definitions, rules, facts consulted on demand). The two mix freely: all steps (a recipe), all reference (a review's rules, this skill), or both. The core decision is where each piece sits on the **information hierarchy**, a ladder ranked by how immediately the agent needs the material:

1. **In-file step** is the top rung: what the agent does, in order.
2. **In-file reference** is consulted on demand. Often a legitimately flat peer-set (every rule of a review on one rung), which is a fine arrangement, not a smell.
3. **Reference file** is reference pushed out into a separate file, reached by a context pointer, loaded only when the pointer triggers. Spans a sibling file in the same folder through fully external reference that lives anywhere and any document can point at.

Push too little down and the top bloats; push too much and you hide material the agent actually needs.

**Progressive disclosure** is the move down the ladder (out of the main file and behind a pointer) so the top stays legible. Not primarily a token optimisation: it is how the hierarchy is protected. Branching is the cleanest disclosure test: inline what every branch needs, and push behind a pointer what only some branches reach. When a document has steps, in-file reference that should be disclosed buries them and turns attending to them into a coin-flip: a variance lever, not just a legibility one.

**Co-location** is the within-file companion: where the ladder decides _how far down_ a piece sits, co-location decides _what sits beside it_ once there. Keep a concept's definition, rules, and caveats under one heading rather than scattered, so reading one part brings its neighbours with it. (Distinct from duplication: that repeats one meaning in two places; scattering fragments one meaning across many.)

**Sprawl** is the failure mode here: a document simply too long, even when every line is live and unique. Attention thins across the excess, and every extra line is one more to keep relevant. The cure is the ladder: disclose reference behind pointers, and split (see "When to split") so each path carries only what it needs.

## Steps and completion criteria

A step earns its place where its order or completeness matters; everywhere else, give the goal, why it matters, and its completion criterion, and leave the path to the agent.

Every step ends on a **completion criterion**, the condition that tells the agent the work is done. Two properties make it a lever:

- **Clarity**: can the agent tell done from not-done? A vague criterion ("understanding reached") invites **premature completion**: ending the step before it is genuinely done, attention slipping to _being done_. The visible steps still ahead (the **post-completion steps**) supply the pull; the criterion's clarity is the resistance. Defend in order: **sharpen the criterion first** (local and cheap); only if it is irreducibly fuzzy _and_ you observe the rush, hide the later steps by splitting the workflow (see "When to split").
- **Demand**: how much it requires. "Every modified model accounted for" forces thorough work where "produce a change list" does not. Demand drives **legwork** (the digging the agent does within the work, latent in the wording rather than written as its own step), and it is not step-bound: "every rule applied" binds a body of flat reference just as "every step done" binds a workflow, which is how an all-reference document still carries an exhaustiveness bar.

A **feedback loop** makes a criterion enforce itself: run the validator, fix what it reports, repeat, and proceed only when it passes. Name the step to return to on failure ("if verification fails, return to step 2"). Give every loop a **bound** and an **escalation path**: cap retries (and low-severity findings when another agent acts on the output, or minor nits loop endlessly) and tell the agent to stop and report blockers rather than weaken or work around the check. When skipping the check isn't acceptable, enforce it in a hook or CI (see "Pruning").

## Degrees of freedom

**Degrees of freedom** is how much the document leaves to the agent's judgement. Match it to the task's fragility and variability:

- **High freedom**: text instructions, where several approaches are valid and the right one depends on context (a code review).
- **Medium freedom**: pseudocode or a script with parameters, where a preferred pattern exists and some variation is acceptable.
- **Low freedom**: one exact script or command, run as written, where the operation is fragile, consistency is critical, or the order must hold (a database migration).

Where several tools would do, give one default with an escape hatch: "use pdfplumber; for scanned PDFs, use pdf2image with pytesseract". Where the output's style or level of detail matters, show **examples** as input/output pairs: they carry both more exactly than a description does. Where its shape matters, give a **template**, as strict as the task is fragile.

A rule **decided in advance** fixes one answer for every case it will meet. Where the right answer already lives in the environment, point at it instead: "match the surrounding code's comment density, naming and idiom" holds in every codebase, where "write one-line comments" is right in some and wrong in others.

Give every rule you keep its condition and its **reason**: when it applies and why. The reason lets the agent carry the rule to cases its wording missed, bounds it so it isn't applied where it doesn't belong, and tells the next editor when it has gone stale.

**Negation** is the weaker way to steer: a prohibition names what to avoid and leaves the agent to guess what to do in its place. Prompt the **positive**: state the target behaviour ("write in flowing prose paragraphs", not "don't use bullet points") so the agent has something to aim at. Keep a prohibition where it is a hard guardrail (a command never to run in the foreground, or a brief note for a boundary enforced outside the document; see "Pruning"), with the positive target beside it.

## When to split

Splitting one document into two spends one of the two loads, so each split has to earn it:

- **By branch**: split where runs take different branches, by domain (`reference/finance.md`, `reference/sales.md`) or by condition ("for tracked changes, see `REDLINING.md`"), and each branch needs material the others never reach, so each path carries only its own.
- **By workflow**: split a workflow across a real context boundary (a hand-off or a subagent dispatch; an inline call leaves everything in context and clears nothing) in two cases: when post-completion steps tempt the agent to rush the one in front of it (hiding them drives more legwork on the current task), or when verification needs a fresh context so the author isn't checking its own work. Beware the reverse: merging workflows exposes each step's later steps to what follows, inviting premature completion.
- **By invocation**, skill-specific: see [`SKILL-MECHANICS.md`](SKILL-MECHANICS.md).

## Leading words

A **leading word** is a compact concept already living in the model's pretraining that the agent thinks with while running the document (_lesson_, _fog of war_, _tracer bullets_). Repeated as a token, never as a sentence, it accumulates a distributed definition and anchors a whole region of behaviour in the fewest tokens, by recruiting priors the model already holds. Coining your own works if you define it clearly, but a made-up word recruits no priors: you pay in definition tokens what a pretrained word gives free; reach for an existing word first.

It anchors twice. In the body, _execution_: the agent reaches for the same behaviour every time the word appears, and inside flat reference it focuses attention on a class of thing to look for. In a pointer, _invocation_: when the same word lives in the user's prompts, the docs, and the codebase, the agent links that shared language to the material and reaches it more reliably.

Use **consistent terminology**: one term per thing, every time ("field" throughout, where a draft drifts between "field", "box" and "control"). Where a document spells the same idea out at several sites, name it once and reuse the name: define the word where it first appears, with every constraint it stands for, then repeat the token.

- "fast, deterministic, low-overhead" at three sites → define a _tight_ loop once as exactly those three, then write _tight_.
- "a loop you believe in" → _red_, turning a fuzzy gate into a binary observable state (the loop goes _red_ on the bug, or it doesn't).

## Pruning

- Keep each meaning in a **single source of truth**: one authoritative place, so changing the behaviour is a one-place edit. **Duplication** (the same meaning in more than one place) costs maintenance and tokens, and inflates a meaning's prominence on the ladder past its real rank. (The accidental inverse of a leading word, which repeats a token on purpose, never the meaning.)
- The **environment** is a source of truth too (`package.json` scripts, config files, the directory layout, `--help` output), and a document that restates it is a **cache**: a copy of a lookup, earning its load only when the lookup is expensive. Cache what the agent cannot find by looking: the unwritten convention, the reason behind a choice, the gotcha no config confesses. Leave the one-file, one-command lookups to the environment, where they cannot go stale.
- Move **enforceable rules** out of prose. A document is advisory: even an always-loaded rule can be missed, and mid-session instructions can be lost to compaction in long runs. Two kinds of rules belong in a linter, hook, permission rule, sandbox, or CI instead: anything a tool can check every time (formatting, lint rules, mandatory test gates), and any boundary whose mistake cannot be undone (secret reads, destructive commands, deploys, merges). Once enforced outside the document, drop the prose rule, or keep at most one plain sentence if the agent (or a permission classifier) needs to know the boundary up front rather than waste turns hitting it.
- Check every line for **relevance**: does it still bear on what the document does? A line loses relevance by never bearing on the task (human-only prose, or a branch that should be disclosed) or by going stale as the behaviour or world it describes changes. The model is part of that world: a rule written to patch a model's gap (a verification ritual, a scripted reasoning step, a fixed process) goes stale once a newer model closes the gap, and then buys extra work with no gain in accuracy. Without a pruning discipline the default fate is **sediment**: stale layers that settle because adding feels safe and removing feels risky, until you must core down through them to find what is still live.
- Hunt **no-ops** sentence by sentence: an instruction the model already obeys by default pays load to say nothing. The test (does it change behaviour versus the default?) is model-relative: settle disputed lines with an evaluation rather than judgement. When a sentence fails, delete the whole sentence rather than trim words from it.
- A vague intensity word (_be thorough_, _be extra careful_) is at best a no-op. Where it does move the agent, it raises effort everywhere instead of at the point the rule meant, adding checks nobody asked for. Replace it with its demand: a sentence saying what thorough means here ("every caller of the changed function read"). **Boosters** (MUST, CRITICAL, IMPORTANT) carry a sharper cost on newer models: they push a scoped rule too wide, making the agent apply it where it doesn't belong. When a rule is seen skipped, sharpen its demand or give it its reason, and raise the harness's effort setting if the work looks shallow overall. Keep a booster only where an evaluation shows the rule skipped without it.
