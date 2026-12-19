# Skill mechanics

The skill-specific branch of [`dear-agent`](SKILL.md): what changes when the document is a skill. Everything else about writing it is the universal reference in `SKILL.md`.

## Limits

Anthropic's published limits for a skill ([skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices), checked December 2026):

- **`name`**: at most 64 characters; lowercase letters, numbers and hyphens only; no XML tags; without the reserved words `anthropic` and `claude` (that ban is enforced by `claude.ai` and the Skills API; Claude Code CLI itself only reserves `synced` and `anthropic-skills` / `anthropic-skills:*` outside a plugin). Consider the gerund form (`processing-pdfs`).
- **`description`**: non-empty, at most 1,024 characters, no XML tags. Write it in third person ("Processes Excel files and generates reports"): it is injected into the system prompt, and "I can" or "You can" there causes discovery problems.
- **`SKILL.md` body**: under 500 lines; split into reference files when approaching that.
- **References one level deep from `SKILL.md`**: link every reference file from `SKILL.md` directly, since a file reached through another reference file may be only partially read.
- **A reference file over 100 lines** opens with a table of contents, so a partial read still shows its full scope.
- **A script** is named with its intent: run it ("Run `analyze_form.py` to extract fields") or read it as reference ("See `analyze_form.py` for the extraction algorithm").

## Invocation

Two choices, trading the two loads:

- A **model-invoked** skill keeps a `description`, so the agent can invoke it autonomously, and other skills can reach it. You can still type its name: model-invocation always _includes_ user reach; a description only ever adds agent discovery, never removes the human's. The description is the skill's top-level context pointer, forced to stay loaded at all times: permanent context load in exchange for discoverability. A model-invoked skill whose content is all reference is also one home for shared reference: another skill can invoke it, so reference needed by several skills lives in one place. Mechanics: omit `disable-model-invocation`, and write a model-facing description carrying the trigger branches (the pointer-writing rules in `SKILL.md` apply in full).
- A **user-invoked** skill strips the description from the agent's reach: only the human typing its name can invoke it, and no other skill can. Zero context load, but it spends cognitive load: you are the index that must remember it exists. Mechanics: set the harness's switch (below); the `description` becomes human-facing: a one-line summary, trigger lists stripped.

Pick model-invocation only when the agent must reach the skill on its own, or another skill must. If it is only ever invoked by hand, make it user-invoked and pay no context load.

The switch differs by harness (checked December 2026): Claude Code and OpenCode read `disable-model-invocation: true`; Codex reads `policy.allow_implicit_invocation: false` in the skill's `agents/openai.yaml`; Antigravity has none, so every skill there stays model-invoked.

Shared reference that two user-invoked skills both need can live in neither: with no descriptions, neither can invoke the other. Push it to a plain file outside the skill system: external reference any skill can point at.

## Splitting by invocation

The invocation split (the branch and workflow splits live in `SKILL.md`): split off a model-invoked skill when you have a distinct leading word that should trigger it on its own (a trigger word you actually use in your prompts), or another skill must reach it. You pay context load for the new always-loaded description, so that independent reach has to be worth it.

## Router skills

When user-invoked skills multiply past what you can remember, that piled-up cognitive load is cured by a **router skill**: one user-invoked skill that names the others and when to reach for each, so the human has one skill to remember instead of many. It can only hint, never invoke them: user-invoked skills have no description, so nothing but the human can reach them.
