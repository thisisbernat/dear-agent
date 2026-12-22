#!/usr/bin/env bash
# Compares skills/ps-claude with the live Claude Code docs and keeps one GitHub issue
# listing the differences. ps-claude-drift-check.timer runs it monthly.
#
# Claude only reads the skill and the downloaded docs, and writes issue.md. This script does
# the downloads, the issue and the notification, so a fetched page can't steer any of them.
set -euo pipefail

repo=thisisbernat/dear-agent
title="ps-claude drift check"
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

step="reading the current issue"
issue=$(gh issue list --repo "$repo" --state open --limit 100 --json number,title,body |
  jq -c --arg title "$title" 'map(select(.title == $title)) | first // empty')
number=$(jq -r '.number // empty' <<<"$issue")
jq -r '.body // empty' <<<"$issue" > current-issue.md

step="comparing the claims with the docs"
claude -p "Follow repo/drift-check/INSTRUCTIONS.md. Today is $(date +%F) and the commit is $commit." \
  --model opus --effort medium \
  --safe-mode --no-session-persistence \
  --permission-mode dontAsk \
  --tools "Read,Grep,Glob,Write,Edit,WebFetch" \
  --allowedTools "Read(./**)" "Edit(./issue.md)" "WebFetch(domain:docs.github.com)" < /dev/null
grep -q '^Checked ' issue.md || { echo "issue.md is missing or incomplete" >&2; exit 1; }

step="updating the issue"
if grep -qE '^## (Differs|Moved)' issue.md; then
  if [ -n "$number" ]; then
    gh issue edit "$number" --repo "$repo" --body-file issue.md >/dev/null
    url="https://github.com/$repo/issues/$number"
  else
    url=$(gh issue create --repo "$repo" --title "$title" --body-file issue.md)
  fi
  count=$(grep -cE '^- \[ \]' issue.md || true)
  echo "$count open items: $url"
  notify -u "$url" "$count open items in the issue"
elif [ -n "$number" ]; then
  gh issue close "$number" --repo "$repo" --comment "Every claim the docs cover holds at commit $commit." >/dev/null
  echo "No differences: closed issue $number"
else
  echo "No differences"
fi
