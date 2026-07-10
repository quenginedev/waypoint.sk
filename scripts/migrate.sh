#!/usr/bin/env bash
# Run framework migrations for a project .wp/ directory.
# Migrations are idempotent scripts in scripts/migrations/.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/version.sh
source "${SCRIPT_DIR}/lib/version.sh"

PROJECT_ROOT="${1:-.}"
REPO_ROOT="${2:-$WAYPOINT_REPO_ROOT}"

run_migrations() {
  local project_root="$1" repo_root="$2"
  local mig_dir="${repo_root}/scripts/migrations"
  local mig applied=0

  [[ -d "$mig_dir" ]] || return 0

  for mig in "$mig_dir"/*.sh; do
    [[ -f "$mig" ]] || continue
    chmod +x "$mig" 2>/dev/null || true
    log "migration: $(basename "$mig")"
    bash "$mig" "$project_root" && applied=$((applied + 1)) || warn "migration failed: $(basename "$mig")"
  done

  local target
  target="$(jq -r '.framework_version // .version' "${repo_root}/manifest.json")"
  write_project_framework_version "$project_root" "$target"

  if [[ "$applied" -gt 0 ]]; then
    log "migrations complete ($applied run); framework_version=$target"
  fi
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  run_migrations "${1:-.}" "${2:-$WAYPOINT_REPO_ROOT}"
fi
