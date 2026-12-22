---
name: ps-claude
description: Configuring Claude Code repositories, workflows, and harness controls. Use when choosing Claude Code primitives, authoring .claude/ rules, subagents, skills, or REVIEW.md, or setting up hooks, permissions, auto mode, sandbox, cloud environments, or PR verification.
---

Claude Code companion to the `dear-agent` skill: map a requirement onto the right Claude Code primitive and configure safe, verified sessions.

Whenever you write or edit prose (`CLAUDE.md`, `.claude/rules/*.md`, `.claude/skills/*/SKILL.md`, `.claude/agents/*.md`, `REVIEW.md`, project instructions), use `dear-agent` for the writing craft rather than repeating it here.

Claude Code's settings keys, slash commands, and CLI flags change frequently. Before emitting exact JSON keys or CLI flags, verify them against the installed CLI (`claude --help`, `claude auto-mode defaults`) or the live docs at `https://code.claude.com/docs/en/<topic>.md`. If the docs disagree with a pattern here, follow the docs and note what changed.

## Primitive router

Pick the lowest-friction primitive that matches the failure cost. Advisory primitives guide the model; enforced primitives block or run deterministically even when context compacts or the model slips. Before answering or editing, read the one branch file your row names, even when the primitive looks familiar: it holds the traps and required settings this table leaves out.

| What you need | Primitive | Enforcement | Read |
| :- | :- | :- | :- |
| Always-on repo facts Claude cannot read from code | `CLAUDE.md` (or `AGENTS.md`) | Advisory | [`AUTHORING.md`](AUTHORING.md) |
| Conventions for specific files or directories | `.claude/rules/*.md` (`paths:`) | Advisory | [`AUTHORING.md`](AUTHORING.md) |
| On-demand workflow, runbook, or app verification | `.claude/skills/*/SKILL.md` (incl. `verify`) | Advisory | [`AUTHORING.md`](AUTHORING.md) |
| Fresh-context specialist or parallel worker | `.claude/agents/*.md` or skill `context: fork` | Advisory + tool/worktree bounds | [`AUTHORING.md`](AUTHORING.md) |
| Criteria for automated PR review | `REVIEW.md` (on default branch) | Advisory | [`AUTHORING.md`](AUTHORING.md) |
| Judgment-based approval without prompts | `autoMode` in `~/.claude/settings.json` | Classifier model | [`SAFETY.md`](SAFETY.md) |
| Block irreversible commands or secret reads | `permissions.deny` + OS `sandbox` | Enforced (harness / OS), with gaps listed there | [`SAFETY.md`](SAFETY.md) |
| Unattended long runs away from laptop secrets | Cloud session (`claude --cloud`) | Enforced (isolated VM) | [`SAFETY.md`](SAFETY.md) |
| Mandatory format, lint, or pre-stop checks | Hooks in `.claude/settings.json` | Enforced (local & single-repo cloud) | [`VERIFICATION.md`](VERIFICATION.md) |
| Unbypassable merge gate & check integrity | CI + `CODEOWNERS` + branch rules | Enforced (GitHub) | [`VERIFICATION.md`](VERIFICATION.md) |
| Audit or configure a repo for long sessions | 5-step repo setup workflow | Mixed | [`VERIFICATION.md`](VERIFICATION.md) |

## Cross-cutting invariants

- **Settings scope and portability**: `~/.claude/settings.json` is personal and machine-local (never sent to cloud sessions). `.claude/settings.json` is committed and shared, loads only when Claude Code starts from the folder containing `.claude`, and carries into single-repo cloud sessions — **not** multi-repo cloud sessions or Project cloud threads. `.claude/settings.local.json` is personal and git-ignored. Managed settings override all three.
- **Keep secrets out of transcripts**: when auditing a repo or user setup, leave `.env*` files and `~/.claude.json` closed. Inspect `~/.claude/settings.json` and `.claude/settings.local.json` structurally (keys and rule counts with `jq`) instead of printing values.
- **Apply `Edit` deny rules last**: deny rules take effect immediately, so batch `Edit(...)` rules protecting hooks, settings, check scripts, and acceptance tests in one final edit after those files are in place.
- **Leave personal and remote controls to the user**: propose snippets or steps for `~/.claude/settings.json`, GitHub branch rules, and cloud environment secrets rather than mutating them on the user's behalf.
- **Pair external enforcement with one plain line**: once a boundary moves to a deny rule, hook, or CI check, drop the prose repetition, keeping at most one plain sentence in `CLAUDE.md` so auto mode and Project cloud threads know the boundary up front.

## Done when

- **Authoring task**: every edited document has been checked with `dear-agent`, and its frontmatter matches the target primitive's exact casing and supported keys (remembering Claude Code silently ignores misspelled keys).
- **Harness or repo setup task**: every gap was checked read-only without exposing secrets, added hooks or checks were exercised in a clean environment (or handed off with exact verification steps when the OS differs), and the reply lists the remaining user-only actions (slash commands, personal settings, GitHub/cloud steps) plus anything that could not be verified.
