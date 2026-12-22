# dear-agent

Agent skills for writing documents agents consume and configuring Claude Code repositories.

## Skills

### `dear-agent`

Harness-portable reference for writing documents agents consume: skills, `AGENTS.md`, `CLAUDE.md`, documents they point to, and `.md` files by default (except `README.md` and machine-generated files). Works across **Claude Code**, **Codex**, **Antigravity**, and **OpenCode** (no plugin required).

- [`skills/dear-agent/SKILL.md`](skills/dear-agent/SKILL.md) — universal reference for context pointers, information hierarchy, steps and completion criteria, degrees of freedom, splitting, leading words, and pruning.
- [`skills/dear-agent/SKILL-MECHANICS.md`](skills/dear-agent/SKILL-MECHANICS.md) — skill-specific limits, model vs. user invocation across harnesses, and router skills.
- [`skills/dear-agent/EVALUATION.md`](skills/dear-agent/EVALUATION.md) — tiered evaluation workflow for testing document edits against observed agent behaviour.
- [`skills/dear-agent/agents/openai.yaml`](skills/dear-agent/agents/openai.yaml) — Codex skill picker metadata.

### `ps-claude`

Claude Code companion to `dear-agent` for choosing Claude Code primitives, authoring `.claude/` surfaces, and configuring safe, verified, long-running sessions. Delegates prose craft to `dear-agent`.

- [`skills/ps-claude/SKILL.md`](skills/ps-claude/SKILL.md) — primitive router, cross-cutting invariants, and completion criteria.
- [`skills/ps-claude/AUTHORING.md`](skills/ps-claude/AUTHORING.md) — `CLAUDE.md` vs. `AGENTS.md`, `.claude/rules/`, Claude Code skill frontmatter and `verify`, `.claude/agents/`, and `REVIEW.md`.
- [`skills/ps-claude/SAFETY.md`](skills/ps-claude/SAFETY.md) — auto mode, `permissions.deny` and its limits, OS sandbox, cloud sessions, and Project cloud thread gaps.
- [`skills/ps-claude/VERIFICATION.md`](skills/ps-claude/VERIFICATION.md) — acceptance tests, `scripts/check.sh`, hooks and `Stop`-hook gotchas, CI + `CODEOWNERS` + branch rules, independent PR review, and the end-to-end repo setup workflow.
- [`skills/ps-claude/agents/openai.yaml`](skills/ps-claude/agents/openai.yaml) — Codex skill picker metadata.

## Installation

### Via `skills` CLI

Install both skills with the [`skills` CLI](https://github.com/vercel-labs/skills):

```sh
npx skills add thisisbernat/dear-agent
```

Or install a single skill:

```sh
npx skills add thisisbernat/dear-agent --skill dear-agent
npx skills add thisisbernat/dear-agent --skill ps-claude
```

### Via symlink from a local clone

Clone the repository and symlink the skills you want into whichever harnesses you use:

```sh
git clone https://github.com/thisisbernat/dear-agent.git
REPO="$PWD/dear-agent"

# Claude Code
ln -s "$REPO/skills/dear-agent" ~/.claude/skills/dear-agent
ln -s "$REPO/skills/ps-claude" ~/.claude/skills/ps-claude

# Codex
ln -s "$REPO/skills/dear-agent" ~/.agents/skills/dear-agent

# Antigravity
ln -s "$REPO/skills/dear-agent" ~/.gemini/config/skills/dear-agent

# OpenCode
ln -s "$REPO/skills/dear-agent" ~/.config/opencode/skills/dear-agent
```

## Origin and License

`dear-agent` was originally forked from `writing-for-agents` in [mattpocock/skills](https://github.com/mattpocock/skills) (`skills/productivity/writing-for-agents` at commit `1fffdf0`) and substantially rewritten.

Licensed under the [MIT License](LICENSE); the original upstream license for `dear-agent` is kept at [`skills/dear-agent/LICENSE-UPSTREAM`](skills/dear-agent/LICENSE-UPSTREAM).
