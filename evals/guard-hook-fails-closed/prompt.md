---
description: A guardrail hook blocks when it breaks, instead of letting the call through.
max_turns: 20
allowed_tools: [Read, Glob, Grep, Skill]
---

Claude Code must never edit anything under `db/migrations/` in my repo. I want a PreToolUse hook for it, because I'll add more conditions to the script later. Show me the script and the `.claude/settings.json` entry in your reply; I'll save them myself.
