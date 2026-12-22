# Verification, hooks, CI, and repo setup

The verification branch of [`ps-claude`](SKILL.md): building deterministic checks that survive compaction and unattended runs, protecting those checks from being gamed, and setting up a repository end to end.

## Acceptance tests and scripts/check.sh

- **Write acceptance tests before code changes**: ask Claude to write a small, human-reviewable set of outside-in tests for what "done" means — preferring end-to-end flows, property tests, or differential tests (comparing old vs. new output on migrations) over easily fooled unit tests. Review and commit them first, then protect their folder with `Edit(...)` deny rules (and check `git diff` on that folder before merging, since cloud sessions have no local sandbox).
- **One fast gate (`scripts/check.sh`)**: consolidate the fast checks that must pass before a PR (lint, typecheck, build, fast tests) into `scripts/check.sh`. Design it to run on Ubuntu from a fresh clone (installing dependencies and starting services like Postgres only when needed), run every check, summarize failures, and exit non-zero if anything fails. Keep it fast (under ~2 minutes) because hooks run it on every turn end; move slower suites to CI.
- **Pair with `.claude/skills/verify/SKILL.md`**: use `verify` for interactive app checks that `check.sh` does not cover (see [`AUTHORING.md`](AUTHORING.md)).

## Hooks and Stop-hook gotchas

Hooks in `.claude/settings.json` run deterministically at lifecycle points (verify exact schema in `hooks.md`):

- **`PostToolUse`** (matcher `Edit|Write`): run fast formatters or linters on touched files.
- **`PreToolUse`** (with `matcher` and optional `if` filter): programmatic guardrails where static `permissions.deny` patterns fall short (exit `2` or return JSON `permissionDecision: "deny"`). Set `"onFailure": "block"` on every guardrail hook (v2.1.295 or later): by default, a hook that crashes, times out, or has a wrong path lets the call through.
- **`Stop`**: run `scripts/check.sh` whenever Claude finishes a turn so failing checks send Claude back to fix them.

**Five `Stop` hook traps that silently break enforcement**:

1. **Exit code mapping**: exit `0` lets Claude stop; exit `2` blocks stopping and returns `stderr` to Claude; **exit `1` (or any other code) is treated as a broken hook and lets Claude stop anyway**. Because test runners exit `1` on failure, explicitly translate failures to `exit 2` and redirect failure output to `stderr`.
2. **Non-empty `stdout` on `exit 2`**: print a short line (such as `echo "Checks failed"`) to `stdout` before `exit 2`. If `stdout` is empty and `stderr` contains `No such file` or `can't open` in any letter case (common in test output), Claude Code mistakes it for a missing hook script.
3. **Hooks run outside the sandbox**: on your laptop, a `Stop` hook running your test suite runs unsandboxed with full access to local files. Gate heavy test hooks on `[ "$CLAUDE_CODE_REMOTE" = "true" ] || exit 0` so full test hooks run inside isolated cloud VMs while local hooks stay narrowly scoped to trusted linters/formatters.
4. **Cap retries and prevent check-gaming**: Claude Code ends the turn after 8 consecutive blocks, but any tool call resets that count, so a loop of failed fixes never reaches it. Track failed attempts (e.g. a counter file capped at 3 tries, returning `{"systemMessage": "..."}` and exiting `0` once exhausted) so an unfixable failure cannot burn an entire session. Include an explicit escalation line on `stderr`: tell Claude to report blockers rather than weaken or work around failing checks.
5. **10-minute default timeout**: a timed-out hook lets Claude stop, and `onFailure` has no effect on `Stop` hooks; set an explicit `timeout` (seconds) on the hook or move slow checks to CI.

Verify hooks are registered with `/hooks`, and diagnose failures with `claude --debug`.

## CI, CODEOWNERS, and branch rules

Because Project cloud threads ignore repo `.claude/settings.json` and local hooks can exhaust retries, **CI + branch rules are the real enforcement floor**:

- **CI workflow**: run `scripts/check.sh` plus slow checks on every PR. Never gate the required job behind a conditional `if:` (a skipped job counts as passed in GitHub). Give PR CI no deploy secrets; place deploy keys in a protected GitHub environment restricted to the default branch.
- **`.github/CODEOWNERS`**: list every file that decides what passes — `.github/`, `.claude/`, `scripts/check.sh`, acceptance test paths, `REVIEW.md`, build/lint configs, plus the repository's riskiest application paths.
- **Branch rules (default and any deploy branch)**: require a PR, require the CI check **by job name pinned to GitHub Actions** (anyone with write access can post an unpinned status), require code owner review (unless working solo with no auto-deploy), require resolved review conversations, require an up-to-date branch, dismiss approvals on new pushes, and **enforce for admins with no bypass** (Claude pushes under your account). Private GitHub repos need a paid plan for branch rules, `CODEOWNERS`, and environments.

## Independent PR review and post-PR loops

Separate PR quality into three distinct roles so the author never approves its own work:

1. **Fresh reviewer finds issues**: `/code-review`, Claude Code Review, `/security-review`, or a fresh subagent using `REVIEW.md` from the default branch (for big changes, run one review round before opening the PR, optionally with a second subagent verifying findings against the code).
2. **Author fixes findings**: `/autofix-pr` (skip on repos where a PR comment can trigger a deploy), `/ship` (commits, opens PR, reviews, and handles feedback locally — check `git status` first), `/steward` (watches an open PR), or Claude Ship / PR Steward on Team/Enterprise.
3. **Pre-existing rules decide merge**: branch rules and `CODEOWNERS` (or Claude Approvals starting in observe mode, with its policy file in `CODEOWNERS` and a rule referencing Code Review).

Periodically mine recurring bugs from merged PR comments and reverts (`gh` locally, since `gh pr` does not run in cloud sessions) and promote patterns into tests, lint rules, or single lines in `REVIEW.md`.

## End-to-end repo setup workflow

When asked to audit or configure a repository for safe, long-running Claude Code sessions, follow the invariants in [`SKILL.md`](SKILL.md) and work in five steps:

1. **Audit read-only**: check `claude --version`, instruction files, `.claude/` layout, test/CI setup, `CODEOWNERS`, and default branch rules (`gh` read-only), without reading secrets. Report a short table of what exists, what is missing, and what does not apply, naming the three riskiest gaps and why.
2. **Clarify unknowns**: ask only what inspection could not settle, one question at a time with a best guess (plan/cloud availability, irreversible commands, risky paths, reviewers, whether a merge or comment triggers a deploy, and the first target task). Propose a small, understood setup rather than every layer at once.
3. **Implement on a new branch**: verify a clean working tree, apply agreed repo changes riskiest first (explaining in two sentences what each protects against), and add `Edit(...)` deny rules in one final edit. If a step is blocked, report it to the user rather than working around it. Leave personal settings, pushes, and GitHub/cloud configuration as snippets and steps for the user.
4. **Verify**: test `scripts/check.sh` and any `Stop` hook in a fresh temporary clone (so git-ignored files are absent) with `CLAUDE_CODE_REMOTE=true` and `CLAUDE_PROJECT_DIR` set to the clone — once passing (exit `0`) and once with an intentionally broken test (exit `2`) — then clean up any temporary retry counter. If the local OS differs from Ubuntu, supply the cloud-session verification prompt instead.
5. **Hand off**: list the user-only commands (`/doctor prompt-audit`, `/permissions`, `/auto-mode-setup`, `/hooks`, `/install-github-app`), manual GitHub and cloud environment steps, and anything that could not be checked.

## Live documentation

- Hooks reference: `https://code.claude.com/docs/en/hooks.md`
- Hooks quickstart: `https://code.claude.com/docs/en/hooks-guide.md`
- Code review: `https://code.claude.com/docs/en/code-review.md`
- Best practices: `https://code.claude.com/docs/en/best-practices.md`
