# Safety, permissions, and isolation

The safety branch of [`ps-claude`](SKILL.md): deciding what stays with the model, what goes to auto mode, what needs deterministic deny rules or OS sandboxing, and how cloud sessions and Project cloud threads change the threat model.

## The irreversibility test

Not every boundary needs a hard rule. Decide with one test: **if Claude gets this wrong once, can you undo it?**

- **Reversible** (wrong implementation, bad refactor): leave it to the model and verification checks.
- **Irreversible** (secret read into a transcript, discarding uncommitted work, force-push, publish, deploy, merge, deleting external data): enforce outside prose via deny rules, sandbox, cloud isolation, or branch rules.

## Permission precedence and auto mode

Tool calls resolve in strict order before running:

1. `PreToolUse` hooks (exit `2` or JSON `permissionDecision: "deny"` blocks immediately)
2. `permissions.deny` (evaluated **before** the auto mode classifier sees the call)
3. `permissions.ask`
4. `permissions.allow`
5. Active permission mode (`auto` classifier by default in interactive sessions; `claude -p` requires `--permission-mode auto` explicitly)

**Auto mode limits and hygiene**:

- **Audit old `permissions.allow` rules** (`/permissions`, `.claude/settings.local.json`): auto mode ignores broad wildcards like `Bash(*)`, but narrower allow rules such as `Bash(git push *)` still bypass the classifier and match `git push --force`. Prune unneeded allow rules, or set `autoMode.classifyAllShell: true` in `~/.claude/settings.json` so every shell command reaches the classifier.
- **Tune trust in `~/.claude/settings.json`**: configure `autoMode.environment` (trusted orgs, repos, domains), `allow`, `soft_deny` (block unless explicitly requested), and `hard_deny` (block even if requested). Keep `"$defaults"` in any list you set, or your array replaces Anthropic's built-in rules. Generate a draft with `/auto-mode-setup` and check it with `claude auto-mode critique` (`claude auto-mode defaults` prints the built-in set).
- **Human-gated pushes locally**: put `Bash(git push *)` in `permissions.ask` in `~/.claude/settings.json` or `.claude/settings.local.json`, never in committed `.claude/settings.json`, or unattended cloud sessions will block waiting for interactive approval.
- **Auto mode is still a model**: it catches most dangerous commands but is not a deterministic guarantee, and it does not make untrusted repos or packages safe. Pair it with deny rules, sandbox, and CI for irreversible actions.

## Deny rules and their limits

Split deny rules by scope:

- **Committed `.claude/settings.json` (project)**:
  - `Read(...)` for git-ignored secret files (discover candidates with `git ls-files --others --ignored --exclude-standard --directory`).
  - `Bash(...)` for irreversible commands: discarding uncommitted work (`git * --hard*`, `git checkout -- *`, `git clean *`, `git restore *`, `git stash drop *`), merging (`gh pr merge *`, `gh api *merge*`), publishing, deploying, or deleting data.
  - `Edit(...)` for files that decide what passes (`.claude/hooks/**`, `.claude/settings.json`, `.claude/settings.local.json`, `scripts/check.sh`, acceptance test folders).
- **Personal `~/.claude/settings.json` (user)**: `Read(~/.ssh/**)`, `Read(~/.aws/**)`, and files exporting shell tokens.

Verify rules loaded by starting a fresh session and checking `/permissions`.

**Four limits deny rules cannot close alone**:

1. **Working directory**: repo `.claude/settings.json` loads only when Claude Code starts from the folder containing `.claude`.
2. **Command text matching**: `Bash(...)` matches the literal command string only (`Bash(git checkout -- *)` misses `git checkout .` and `sh -c 'git checkout -- .'`).
3. **Indirect reads and writes**: `Read(/.env)` covers only the root file (use `Read(.env)` for subdirectories, and list `.env.production` separately). It catches `cat`/`head`/`sed` naming the file, but not `grep -r`, `source .env`, or a test runner / dependency script reading `.env`. `Edit(...)` rules have the same gap: they catch `sed`, `tee`, and redirects naming the file, but a script run through `Bash` can still rewrite a protected test or `check.sh`. With the sandbox on, both kinds of rule also bind child processes; on Linux and WSL2 an `Edit` rule does so only for plain paths or a trailing `/**`. Without it, CI + `CODEOWNERS` is what catches the change.
4. **Built-in tools and cloud gaps**: deny rules do not cover built-in GitHub tools in cloud sessions, and Project cloud threads ignore repo `.claude/settings.json` completely.

## OS sandbox

On macOS (Seatbelt) and Linux/WSL2 (`bubblewrap` + `socat`; unavailable on native Windows), the sandbox confines **shell commands and every child process they spawn** (including dependencies and test runners) at the OS level: enforcing `Read` and `Edit` deny rules, restricting writes to the project and temp directories, hiding common credential locations such as `~/.ssh` and `~/.aws` (v2.1.341 or later, and not in some Claude Desktop sessions), and gating outbound network hosts.

Use it to limit accidents. Anthropic's docs state it is not a security boundary, since whoever chooses the commands Claude runs, such as a malicious repo, can get around it. Run untrusted code in a cloud session, container, or VM instead.

Strict user posture in `~/.claude/settings.json` (verify exact keys against `settings-reference.md`):

- `sandbox.enabled: true` and `sandbox.failIfUnavailable: true` (refuse to start unsandboxed).
- `sandbox.autoAllowBashIfSandboxed: false` (the default since v2.1.324; commands still pass permission rules and classifier).
- `sandbox.allowUnsandboxedCommands: false` (prevent retrying blocked commands outside the sandbox).
- `sandbox.credentials.envVars`: add a `mode: "deny"` entry for every sensitive token exported in your shell, plus a `Read` deny rule for the file exporting it.
- `sandbox.credentials.files`: npm, GitHub CLI, Git-over-HTTPS, Docker, and Kubernetes credentials stay readable by default because everyday commands use them. Add a `mode: "deny"` entry for each one the project's commands can work without.
- Network: list required hosts in `sandbox.network.allowedDomains`; set `strictAllowlist: true` if you do not want the classifier allowing extra hosts.

**Sandbox traps**:

- **Scope**: covers shell commands only — Claude's built-in file tools, MCP servers, and hooks still run outside the sandbox on your machine.
- **Repo override risk**: a cloned repo's `.claude/settings.json` can loosen or disable sandbox settings; inspect it before running Claude in an untrusted repo.
- **`excludedCommands`**: commands listed here run completely unsandboxed. Keep this list to narrow single tools that cannot run sandboxed (never test runners or broad wildcards like `"docker *"`), and run Docker- or database-heavy test suites in cloud sessions instead.
- **Git and tests**: git over SSH fails with SSH keys blocked (push locally or use a narrowly scoped repo token); give tests their own fake env values rather than real secrets.

Test a sandbox config in one session with `claude --settings '{"sandbox":{"enabled":true,"allowUnsandboxedCommands":false}}'` and verify `touch ../hello.txt` fails.

## Cloud sessions and Project cloud threads

Cloud sessions (`claude --cloud`, configured via `/remote-env` or `claude.ai/code`) run on a disposable Ubuntu VM with a fresh clone — no laptop `.env` files, no SSH keys, GitHub auth injected outside the VM, and sessions continue when your laptop closes.

- **Environment settings**: set **Network access** to `Limited` (for private code, uncheck *Allow package managers* and allowlist only needed domains including your package registry). Keep the **setup script** under ~5 minutes so it caches, and check its output on the first run (web/desktop sessions may start anyway if it fails). Put test config in **Environment variables** (readable by Claude) and real API keys only in **Network secrets** with minimal scope (injected outbound so Claude never sees the key). Turn off unneeded connectors.
- **Services and branches**: services like Postgres are not running automatically at session start — start them in `scripts/check.sh`. Push your branch before running `claude --cloud` (without the GitHub App, it uploads local tracked files including uncommitted edits).
- **What carries over across environments**:

| Control | Local machine | Cloud session (one repo) | Project cloud thread / multi-repo cloud |
| :- | :- | :- | :- |
| Root `CLAUDE.md` | Yes | Yes | Yes |
| Auto mode | Default | Usually (verify mode) | Default |
| `~/.claude/settings.json` (`autoMode`, `sandbox`) | Yes | No | No |
| Repo `.claude/settings.json` (deny rules, hooks) | Yes | Yes | **No** |
| Repo skills | Yes | Yes | Usually |
| CI + `CODEOWNERS` + branch rules | Yes | Yes | Yes |

Because Project cloud threads do not load repo deny rules or hooks (and can use every connector on your account), give a Project environment only secrets and hosts safe for every thread, state done criteria and off-limits files in project instructions, and rely on CI + `CODEOWNERS` + branch rules as the real enforcement layer.

## Live documentation

- Permissions and rule syntax: `https://code.claude.com/docs/en/permissions.md`
- Settings files and precedence: `https://code.claude.com/docs/en/settings.md`
- Sandboxing: `https://code.claude.com/docs/en/sandboxing.md` (overview), `https://code.claude.com/docs/en/sandbox-setup.md` (setup), `https://code.claude.com/docs/en/sandbox-reference.md` (what is covered), `https://code.claude.com/docs/en/settings-reference.md` (exact keys)
- Cloud sessions: `https://code.claude.com/docs/en/claude-code-on-the-web.md`
- Cloud environments (network, secrets, setup scripts, what carries over): `https://code.claude.com/docs/en/cloud-environments.md`
