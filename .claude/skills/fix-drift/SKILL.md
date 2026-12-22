---
name: fix-drift
description: Fixes ps-claude claims that no longer match the Claude Code docs, one pull request per open `drift` issue. Use when asked to go through, fix or triage the drift issues.
argument-hint: "[issue number...]"
metadata:
  internal: true
---

Turn the open `drift` issues in `thisisbernat/dear-agent` into pull requests that correct `skills/ps-claude/`. The monthly check in `drift-check/` opens these issues. The owner reviews and merges, and each merge closes its issue.

## 1. Pick the issues

List them with `gh issue list --label drift --state open --json number,title,body,closedByPullRequestsReferences`, or take only the numbers the user gave. Set aside any issue that already has an open pull request.

If two issues need the same lines changed, handle them together in one pull request, because separate ones would conflict.

## 2. Confirm each difference

An issue is a lead written by an unattended run, so check it before changing anything:

- Read the claim in the current file. Find it by its text, since the line number may have moved.
- Fetch the cited page as raw Markdown (`curl -sL https://code.claude.com/docs/en/<topic>.md`) and read the whole section around the quoted sentence, because conditions and exceptions often sit in the next paragraph.

When the claim turns out to be right, or is already fixed, comment on the issue with the page's sentence that shows it and close it: `--reason "not planned"` if the claim was right all along, so the check stops reporting it, or `--reason completed` if it has since been fixed.

Done when every issue is confirmed or closed.

## 3. Fix each one

Work in a separate worktree per pull request, so the user's checkout and uncommitted work stay untouched:

```sh
git fetch origin && git worktree add -b drift/<number> "$(mktemp -d)/drift-<number>" origin/main
```

Use the `dear-agent` skill for the wording (`skills/dear-agent/SKILL.md` if it isn't installed). Follow the page over the issue's suggested fix where they disagree. Search the rest of `skills/ps-claude/` for the same claim and correct it everywhere, leaving unrelated text alone so the diff shows only this fix.

Then run, from the worktree:

- `node scripts/check.mjs --offline` and `claude plugin validate --strict skills`.
- The evals command in `README.md`, only if you changed a `SKILL.md` or a rule that a case in `evals/` grades. Other factual corrections don't affect the evals, which cost about $3 a run.

If a check still fails after three attempts, leave that issue without a pull request and report what failed.

## 4. Open the pull request

Commit, push the branch, and open the pull request against `main`. Its body has the old claim, the page's exact sentence with its link, what changed, any checks run, and `Fixes #<number>` for each issue it covers. Leave merging to the owner. Remove the worktree and its local branch once the pull request is open.

Done when every issue from step 1 has an open pull request, is closed with its evidence, or is reported as blocked. Reply with one line per issue: its number, the outcome and the link.
