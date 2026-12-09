# dear-agent

An agent skill for writing documents agents consume: skills, `AGENTS.md`, `CLAUDE.md`, and documents they point to.

Works portably across **Claude Code**, **Codex**, **Antigravity**, and **OpenCode** (no plugin required).

## Contents

- [`skills/dear-agent/SKILL.md`](skills/dear-agent/SKILL.md) — universal reference for context pointers, information hierarchy, steps and completion criteria, degrees of freedom, splitting, leading words, and pruning.
- [`skills/dear-agent/SKILL-MECHANICS.md`](skills/dear-agent/SKILL-MECHANICS.md) — skill-specific limits, model vs. user invocation across harnesses, and router skills.
- [`skills/dear-agent/EVALUATION.md`](skills/dear-agent/EVALUATION.md) — tiered evaluation workflow for testing document edits against observed agent behaviour.
- [`skills/dear-agent/agents/openai.yaml`](skills/dear-agent/agents/openai.yaml) — Codex skill picker metadata.

## Installation

### Via `skills` CLI

Install with the [`skills` CLI](https://github.com/vercel-labs/skills):

```sh
npx skills add thisisbernat/dear-agent
```

### Via symlink from a local clone

Clone the repository and symlink `skills/dear-agent` into whichever harnesses you use:

```sh
git clone https://github.com/thisisbernat/dear-agent.git
REPO="$PWD/dear-agent"

# Claude Code
ln -s "$REPO/skills/dear-agent" ~/.claude/skills/dear-agent

# Codex
ln -s "$REPO/skills/dear-agent" ~/.agents/skills/dear-agent

# Antigravity
ln -s "$REPO/skills/dear-agent" ~/.gemini/config/skills/dear-agent

# OpenCode
ln -s "$REPO/skills/dear-agent" ~/.config/opencode/skills/dear-agent
```

## Origin and License

Originally forked from `writing-for-agents` in [mattpocock/skills](https://github.com/mattpocock/skills) (`skills/productivity/writing-for-agents` at commit `1fffdf0`) and substantially rewritten.

Licensed under the [MIT License](LICENSE); the original upstream license is kept at [`skills/dear-agent/LICENSE-UPSTREAM`](skills/dear-agent/LICENSE-UPSTREAM).
