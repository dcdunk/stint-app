#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
npm run -s lint
npm run -s format:check
npm test --silent
npm run -s build
