# dear-agent

Agent skills for writing documents agents consume and configuring Claude Code repositories.

## Skills

### `dear-agent`

Harness-portable reference for writing documents agents consume: skills, `AGENTS.md`, `CLAUDE.md`, documents they point to, and `.md` files by default (except files people read, such as `README.md`, `CONTRIBUTING.md` and documentation-site pages, and machine-generated files). Works across **Claude Code**, **Codex**, **Antigravity**, and **OpenCode** (no plugin required).

- [`skills/dear-agent/SKILL.md`](skills/dear-agent/SKILL.md) — universal reference for context pointers, information hierarchy, steps and completion criteria, degrees of freedom, splitting, leading words, and pruning.
- [`skills/dear-agent/SKILL-MECHANICS.md`](skills/dear-agent/SKILL-MECHANICS.md) — skill-specific limits, model vs. user invocation across harnesses, and router skills.
- [`skills/dear-agent/EVALUATION.md`](skills/dear-agent/EVALUATION.md) — tiered evaluation workflow for testing document edits against observed agent behaviour.
- [`skills/dear-agent/agents/openai.yaml`](skills/dear-agent/agents/openai.yaml) — Codex skill picker metadata.

### `ps-claude`

Claude Code companion to `dear-agent` for choosing Claude Code primitives, authoring `.claude/` surfaces, and configuring safe, verified, long-running sessions. Requires `dear-agent`, which it delegates prose craft to.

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

Or install `dear-agent` on its own (`ps-claude` needs it, so install both to use `ps-claude`):

```sh
npx skills add thisisbernat/dear-agent --skill dear-agent
```

### From a local clone

Clone the repository and link the skills into whichever harnesses you use:

```sh
git clone https://github.com/thisisbernat/dear-agent.git
REPO="$PWD/dear-agent"

# Claude Code
mkdir -p ~/.claude/skills
ln -s "$REPO/skills/dear-agent" ~/.claude/skills/dear-agent
ln -s "$REPO/skills/ps-claude" ~/.claude/skills/ps-claude

# Codex and OpenCode
mkdir -p ~/.agents/skills
ln -s "$REPO/skills/dear-agent" ~/.agents/skills/dear-agent

# Antigravity (a copy: it can refuse to read a skill through a symlink)
mkdir -p ~/.gemini/config/skills
cp -R "$REPO/skills/dear-agent" ~/.gemini/config/skills/
```

The symlinked skills update with `git pull`; repeat the Antigravity copy after each pull.

## Development

Every push runs [`scripts/check.mjs`](scripts/check.mjs), which checks the skill size limits and all links, and `claude plugin validate`. To run them locally:

```sh
node scripts/check.mjs    # add --offline to skip external links
claude plugin validate --strict . && claude plugin validate --strict skills
```

Before pushing a change to a skill's rules or description, run the evals in [`evals/`](evals). They give Claude Code four small tasks, three times with the skills and three times without, and report the difference:

```sh
claude plugin eval . --trust-plugin --scaffold --allow-tools Write Edit --no-publish -j 6 --max-cost-usd 8
```

The 24 runs take about a minute and cost around $3 at list price, counted against your Claude plan. One miss in three runs can be chance, so repeat that case with `--case <name> --runs 9 --ablation none` before changing a skill over it. `small-edit-no-report` guards against a past mistake in `dear-agent`, so it should pass with and without the skills. The evals cover Claude Code only.

On the first of each month, [`drift-check/run.sh`](drift-check/run.sh) has `claude -p` compare `ps-claude` with the live Claude Code docs, and opens an issue labelled `drift` for each new difference. The repo's own [`fix-drift`](.claude/skills/fix-drift/SKILL.md) skill then fixes each one in a pull request: run `/fix-drift`, or `/fix-drift 12` for one issue. To reject a difference, close its issue as not planned and it won't be reported again. A systemd user timer starts the check. To install the timer from a checkout at `~/Projects/thisisbernat/dear-agent`:

```sh
systemctl --user link "$PWD"/drift-check/ps-claude-drift-check.{service,timer}
systemctl --user enable --now ps-claude-drift-check.timer
```

## Origin and License

`dear-agent` was originally forked from `writing-for-agents` in [mattpocock/skills](https://github.com/mattpocock/skills) (`skills/productivity/writing-for-agents` at commit `1fffdf0`) and substantially rewritten.

Licensed under the [MIT License](LICENSE); the original upstream license for `dear-agent` is kept at [`skills/dear-agent/LICENSE-UPSTREAM`](skills/dear-agent/LICENSE-UPSTREAM).
