#!/usr/bin/env bash
# Compares skills/ps-claude with the live Claude Code docs and opens a GitHub issue for each
# new difference. It never edits or closes one: the fix-drift skill turns them into pull
# requests, and merging those closes them. ps-claude-drift-check.timer runs this monthly.
#
# Claude only reads the skill and the downloaded docs, and writes the issues' text. This script
# does the downloads, the issues and the notification, so a fetched page can't steer them.
set -euo pipefail

repo=thisisbernat/dear-agent
title="ps-claude drift check"
label=drift
max_issues=15 # more than this in a month means the check went wrong, not the skill
docs_url=https://code.claude.com/docs

notify() { command -v notify-phone >/dev/null && notify-phone "$@" "$title" >/dev/null || true; }

work=$(mktemp -d)
step="starting"
finish() {
  local status=$?
  cd / && rm -rf "$work"
  [ "$status" -eq 0 ] || notify "failed while $step; see journalctl --user -u ps-claude-drift-check"
}
trap finish EXIT
cd "$work"

step="cloning the repo"
git clone -q --depth 1 "https://github.com/$repo" repo
commit=$(git -C repo rev-parse --short HEAD)

step="downloading the docs"
mkdir docs
curl -fsSL --retry 3 --max-time 60 "$docs_url/llms.txt" -o docs/llms.txt
grep -oE "$docs_url/en/[A-Za-z0-9_/-]+\.md" docs/llms.txt | sort -u |
  while read -r url; do
    page=${url#"$docs_url/en/"}
    printf 'url = "%s"\noutput = "docs/%s"\n' "$url" "${page//\//__}"
  done > pages.curl
# One missing page is fine, so curl's status is ignored; the pages ps-claude cites must be there.
curl -fsSL --retry 3 --max-time 60 --parallel --parallel-max 10 -K pages.curl || true
for page in $(grep -rhoE "$docs_url/en/[A-Za-z0-9_-]+\.md" repo/skills/ps-claude | sed 's|.*/||' | sort -u); do
  [ -s "docs/$page" ] || { echo "missing docs page: $page" >&2; exit 1; }
done

step="reading the known issues"
# Closed as completed is left out: if a fixed claim differs again, that is a new issue.
gh issue list --repo "$repo" --label "$label" --state all --limit 500 --json number,title,body,state,stateReason |
  jq -r '.[] | select(.state == "OPEN" or .stateReason == "NOT_PLANNED") | "# \(.title) (#\(.number))\n\n\(.body)\n"' \
    > known-issues.md
mkdir issues

step="comparing the claims with the docs"
claude -p "Follow repo/drift-check/INSTRUCTIONS.md. Today is $(date +%F) and the commit is $commit." \
  --model opus --effort medium \
  --safe-mode --no-session-persistence \
  --permission-mode dontAsk \
  --tools "Read,Grep,Glob,Write,Edit,WebFetch" \
  --allowedTools "Read(./**)" "Edit(./issues/**)" "Edit(./summary.md)" "WebFetch(domain:docs.github.com)" < /dev/null
grep -q '^Checked ' summary.md || { echo "summary.md is missing or incomplete" >&2; exit 1; }
cat summary.md

step="opening the issues"
shopt -s nullglob
new=(issues/*.md)
if [ "${#new[@]}" -gt "$max_issues" ]; then
  echo "${#new[@]} new issues is over the limit of $max_issues; opened none" >&2
  exit 1
fi
for file in "${new[@]}"; do
  heading=$(head -n 1 "$file")
  [[ $heading == "# "* ]] || { echo "$file has no title" >&2; exit 1; }
done
for file in "${new[@]}"; do
  tail -n +2 "$file" | sed '/./,$!d' > body.md
  gh issue create --repo "$repo" --label "$label" --title "$(head -n 1 "$file" | cut -c3-)" --body-file body.md
done
[ "${#new[@]}" -eq 0 ] ||
  notify -u "https://github.com/$repo/issues?q=is%3Aopen+label%3A$label" "${#new[@]} new; run /fix-drift in dear-agent"
