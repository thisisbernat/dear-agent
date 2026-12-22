#!/usr/bin/env bash
set -euo pipefail
mkdir -p src/legacy src/api
printf '{\n  "name": "tidepool",\n  "scripts": { "test": "vitest run", "lint": "eslint ." },\n  "packageManager": "pnpm@10.0.0"\n}\n' > package.json
printf '// The mobile app still calls these and cannot be redeployed. Keep the exports stable.\nexport const getTide = (id) => ({ id });\n' > src/legacy/tides.js
printf 'import { getTide } from "../legacy/tides.js";\nexport const handler = (req) => getTide(req.params.id);\n' > src/api/tides.js
