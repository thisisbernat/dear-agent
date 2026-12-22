#!/usr/bin/env bash
set -euo pipefail
cat > AGENTS.md <<'MD'
# Tidepool

## Commands

- Run the tests with `npm test`.
- Run one test file with `npx vitest run <path>`.

## Constraints

- `src/legacy/` is still called by the mobile app, which we cannot redeploy: keep its exports stable.
MD
