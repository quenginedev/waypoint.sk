#!/usr/bin/env bash
# Project-local automated assertion runner for verification-checkpoint.
# Copy to: .wp/hooks/run-assertions.sh (chmod +x)
# Customize commands for your stack. All commands must exit 0 for the gate to proceed to validator.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

if [[ -f package.json ]]; then
  if command -v pnpm >/dev/null 2>&1 && [[ -f pnpm-lock.yaml ]]; then
    PM=pnpm
  elif command -v yarn >/dev/null 2>&1 && [[ -f yarn.lock ]]; then
    PM=yarn
  else
    PM=npm
  fi

  if jq -e '.scripts.typecheck' package.json >/dev/null 2>&1; then
    $PM run typecheck
  fi
  if jq -e '.scripts.lint' package.json >/dev/null 2>&1; then
    $PM run lint
  fi
  if jq -e '.scripts.test' package.json >/dev/null 2>&1; then
    $PM test -- --run --passWithNoTests 2>/dev/null || $PM test
  fi
  exit 0
fi

if [[ -f Cargo.toml ]]; then
  cargo check
  cargo clippy -- -D warnings
  exit 0
fi

if [[ -f pyproject.toml || -f setup.py ]]; then
  if command -v ruff >/dev/null 2>&1; then
    ruff check .
  fi
  if command -v pytest >/dev/null 2>&1; then
    pytest -q
  fi
  exit 0
fi

echo "verification-checkpoint: no run-assertions.sh customization and no known project manifest — skipping automated assertions"
exit 0
