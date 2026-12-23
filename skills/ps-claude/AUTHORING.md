# Authoring Claude Code surfaces

The authoring branch of [`ps-claude`](SKILL.md): Claude Code–specific file locations, loading rules, frontmatter traps, and review conventions. Use `dear-agent` for the prose inside every file below, and `/doctor prompt-audit` plus `/context` to trim existing files.

## CLAUDE.md, CLAUDE.local.md, and AGENTS.md

Claude Code concatenates instruction files from broadest scope to narrowest at startup:

1. Managed policy (org-deployed)
2. User (`~/.claude/CLAUDE.md`)
3. Project (`./CLAUDE.md` or `./.claude/CLAUDE.md`, plus ancestor directories; subdirectory `CLAUDE.md` files load lazily when Claude reads files there)
4. Project rules (`.claude/rules/**/*.md` without `paths`)
5. Local (`./CLAUDE.local.md`, personal and git-ignored)

Auto memory (`MEMORY.md`, per repository across worktrees) also loads up to its first 200 lines or 25 KB when enabled.

**`AGENTS.md` interaction**: under the default `claude-md-or-agents-md` mode, Claude Code reads `AGENTS.md` only when no `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md` exists in the working directory or above it. Adding a personal `CLAUDE.local.md` to an `AGENTS.md` repo silently stops Claude Code from reading `AGENTS.md`. To keep both, set **Project instructions** to `claude-md-and-agents-md` in `/config` (or import `@AGENTS.md` from `CLAUDE.md`). `.claude/rules/` and `~/.claude/CLAUDE.md` continue loading alongside `AGENTS.md`.

Keep `CLAUDE.md` to facts the code cannot show (exact test/build commands, unwritten constraints, legacy consumers, and one-line notes for boundaries enforced in settings or CI).

## Path-scoped rules (.claude/rules/)

Place modular rules under `.claude/rules/` (discovered recursively, including subdirectories).

- **Without `paths`**: loads at session startup like `CLAUDE.md`.
- **With `paths`**: loads on demand when Claude reads, writes, or edits a matching file (including single-file `cat`/`head` reads). Patterns are globs relative to the directory containing `.claude` (for `~/.claude/rules/`, relative to the primary working directory).
- **Frontmatter trap**: `paths` (YAML list or comma-separated string) is the only key Claude Code reads in a rule; other keys are ignored silently, and invalid YAML causes the rule to load unconditionally at startup. Run `claude --debug` to catch parse errors.
- **Symlink trap**: symlinks pointing outside the working directory require external-import approval and ignore `paths`. Use `~/.claude/rules/` for personal rules shared across repos.

## Claude Code skills (.claude/skills/)

Universal skill limits and invocation tradeoffs live in `dear-agent` (`SKILL-MECHANICS.md`). Claude Code–specific mechanics:

- **Frontmatter casing and validation**: fields use `kebab-case` (except `when_to_use`), and `---` must be line 1. Claude Code CLI silently ignores unrecognized keys; `claude.ai`, the Skills API, and `package_skill.py` reject any key outside the six Agent Skills spec fields (`name`, `description`, `license`, `compatibility`, `metadata`, `allowed-tools`). When a skill must upload to `claude.ai` or the Skills API, stick to those six keys and avoid Claude Code–only body features (like `` !`cmd` `` injection) or runtime package installs that hosted runtimes lack.
- **Execution isolation (`context: fork`)**: runs the skill in a fresh subagent (paired with `agent:` for the subagent type). `background` defaults to `true` with `context: fork`; set `background: false` when the calling turn must wait for the result.
- **Scope and invocation switches**:
  - `paths`: activates the skill only for matching files.
  - `disable-model-invocation: true`: user-only `/name` invocation; also prevents preloading into subagents and running from session-scoped scheduled tasks.
  - `user-invocable: false`: hides background-knowledge skills from `/` while keeping them model-invocable.
- **Tool, effort, and hook overrides**: `allowed-tools` pre-approves tools for the turn/fork; `disallowed-tools` denies them; `effort` overrides the session's level for the turn, and `model` does the same only when the user types `/name` (when Claude invokes the skill, the session keeps its model; with `context: fork`, both apply to the fork); `hooks` attaches lifecycle hooks scoped to the skill; `argument-hint` / `arguments` and `` !`cmd` `` dynamic injection parameterize slash runs. For MCP tools, use `ServerName:tool_name` in prose, but `mcp__<server>__<tool>` (or `mcp__<server>__*`) in `allowed-tools`, subagent `tools`/`disallowedTools`, and `permissions` rules.
- **The `verify` skill convention (`.claude/skills/verify/SKILL.md`)**: document how to run and exercise the project the way a real user does (install, start, seed test data, exercise the changed path, try a failing case, capture output or a screenshot). Write it so it runs headless from a fresh clone in a cloud session. Claude Code reminds Claude to follow `verify` before committing, and `/verify` uses or scaffolds it; because it is still advisory prose, pair it with hooks and CI for checks that cannot be skipped (see [`VERIFICATION.md`](VERIFICATION.md)).

## Custom subagents (.claude/agents/)

Subagents live in `.claude/agents/` (project) or `~/.claude/agents/` (user) as Markdown files whose body is the subagent's system prompt.

- **Frontmatter casing and validation**: fields use `camelCase` (`name` and `description` required; names cannot contain `:`). Misspelled keys are silently ignored; run `claude --debug` and check `~/.claude/debug/<session-id>.txt` for `does not recognize or apply`.
- **High-leverage fields**:
  - `tools` / `disallowedTools`: restrict capabilities. **Trap**: `disallowedTools` with a specifier like `Bash(git push *)` removes the entire `Bash` tool. To block specific commands, use `permissions.deny` in settings, which covers the main conversation and every subagent. A `PreToolUse` hook in the subagent's `hooks` frontmatter limits the block to that subagent, but a project subagent runs without its frontmatter hooks until that exact folder is trusted (a trusted parent folder or a `claude -p` run doesn't count), and only the debug log says so.
  - `permissionMode`: e.g. `dontAsk`, `acceptEdits`, `auto`. **Trap**: it applies only while the main session is in `default` or `dontAsk`; in `auto` (the interactive default), `acceptEdits`, `bypassPermissions`, or `plan`, the subagent takes the main session's mode. Make a reviewer read-only with `tools: Read, Grep, Glob`, leaving out `Bash` because it can write files.
  - `isolation: worktree`: gives parallel editing subagents separate git worktrees to avoid file collisions.
  - `maxTurns`: bounds unattended subagent loops.
  - `skills`: preloads full skill contents at startup (not just descriptions).
  - `omitClaudeMd: true`: omits user/project/local `CLAUDE.md` when a subagent should act strictly on its delegation prompt.
  - `memory`: `user`, `project`, or `local` for cross-session specialist notes.
  - `model` / `effort`: match cost and reasoning depth to the specialist's job.
- **Plugin limit**: `permissionMode`, `mcpServers`, and `hooks` in subagent frontmatter are ignored for plugin-distributed subagents.

## PR review criteria (REVIEW.md)

Place a short, owner-authored `REVIEW.md` at the repo root so automated reviewers know what matters. Include five things:

1. **What failure means here** (always Important — e.g. cross-tenant data leak, silent data loss).
2. **Evidence bar**: require a file and line for every claim about behaviour, and flag pattern-wide bugs so every instance gets fixed.
3. **Regression watches**: specific fragile areas and what broke there previously.
4. **Skip list**: lockfiles, generated code, and anything CI already checks.
5. **Nit cap** (e.g. style and naming are Nits, at most five): when another agent auto-fixes review comments, uncapped nits trigger endless review/fix loops.

**Enforcement gotchas**: `/code-review` and Claude Code Review read `REVIEW.md` from the **default branch**, except that Code Review reads the base branch's copy when a PR targets another branch protected by a ruleset. Neither reads the PR's own changes, so a PR cannot weaken its own review criteria (the GitHub Action does not read the file automatically). In Code Review, leniency rules like nit caps only take effect when branch rules protect the default branch.

## Live documentation

- Memory, `AGENTS.md`, and `.claude/rules/`: `https://code.claude.com/docs/en/memory.md`
- Skills frontmatter and dynamic injection: `https://code.claude.com/docs/en/skills.md`
- Custom subagents: `https://code.claude.com/docs/en/sub-agents.md`
- `REVIEW.md`: `https://code.claude.com/docs/en/code-review-customize.md`
