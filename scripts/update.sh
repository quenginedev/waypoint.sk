#!/usr/bin/env bash
# Update Waypoint Skills toolkit and optionally project .wp/ framework shell.
#
# Usage:
#   ./scripts/update.sh [--platform auto|NAME|all] [--global|--local] [--project] [--check] [--force] [--from PATH|URL]
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=lib/version.sh
source "${SCRIPT_DIR}/lib/version.sh"

SCOPE="global"
MODE="symlink"
FROM=""
PLATFORM="auto"
PROJECT=false
CHECK_ONLY=false
FORCE=false
REPO_ROOT=""
PROJECT_ROOT="$(pwd)"

usage() {
  cat <<'EOF'
Waypoint Skills updater

Usage: update.sh [options]

Options:
  --platform NAME   cursor | claude | codex | antigravity | copilot | gemini_cli | auto | all
  --global          User-level config (default)
  --local           Project-level config in current directory
  --copy            Copy files instead of symlinking (detected from existing install if omitted)
  --project         Also refresh .wp/ framework shell in current git project
  --check           Dry-run: show version drift only
  --force           Update --project even if missions are in progress
  --from PATH|URL   Source repo path or git URL
  -h, --help        Show help

Examples:
  npx waypoint-skills update
  npx waypoint-skills update --check
  npx waypoint-skills update --project
  npx waypoint-skills update --platform cursor --global
EOF
  exit "${1:-0}"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --platform) PLATFORM="$2"; shift 2 ;;
    --global) SCOPE="global"; shift ;;
    --local) SCOPE="local"; shift ;;
    --copy) MODE="copy"; shift ;;
    --project) PROJECT=true; shift ;;
    --check) CHECK_ONLY=true; shift ;;
    --force) FORCE=true; shift ;;
    --from) FROM="$2"; shift 2 ;;
    --project-root) PROJECT_ROOT="$2"; shift 2 ;;
    -h|--help) usage 0 ;;
    *) die "Unknown option: $1 (try --help)" ;;
  esac
done

REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

if [[ -n "$FROM" ]]; then
  if [[ "$FROM" =~ ^https?:// || "$FROM" =~ ^git@ ]]; then
    TMPDIR="$(mktemp -d)"
    trap 'rm -rf "$TMPDIR"' EXIT
    log "cloning $FROM ..."
    git clone --depth 1 "$FROM" "$TMPDIR/waypoint.sk"
    REPO_ROOT="$TMPDIR/waypoint.sk"
    WAYPOINT_REPO_ROOT="$REPO_ROOT"
  elif [[ -d "$FROM" ]]; then
    REPO_ROOT="$(cd "$FROM" && pwd)"
    WAYPOINT_REPO_ROOT="$REPO_ROOT"
  else
    die "--from path not found: $FROM"
  fi
fi

command -v jq >/dev/null 2>&1 || die "jq required (brew install jq / apt install jq)"

resolve_platforms() {
  case "$PLATFORM" in
    auto)
      local detected
      detected="$(detect_installed_platforms)"
      if [[ -n "${detected// /}" ]]; then
        echo "$detected"
      else
        echo "cursor"
      fi
      ;;
    all)
      list_platforms
      ;;
    *)
      list_platforms | grep -qxF "$PLATFORM" || die "Unknown platform: $PLATFORM"
      echo "$PLATFORM"
      ;;
  esac
}

print_version_report() {
  local shipped_pkg shipped_fw installed_fw install_mode="" p
  shipped_pkg="$(manifest_package_version)"
  shipped_fw="$(manifest_framework_version)"
  installed_fw="$(read_project_framework_version "$PROJECT_ROOT")"

  echo "Waypoint Skills version report"
  echo "  package (shipped):    v${shipped_pkg}"
  echo "  framework (shipped):  v${shipped_fw}"
  if [[ -d "${PROJECT_ROOT}/.wp" ]]; then
    if [[ -n "$installed_fw" ]]; then
      echo "  framework (project):  v${installed_fw}"
      if version_lt "$installed_fw" "$shipped_fw"; then
        echo "  project drift:        BEHIND — run: npx waypoint-skills update --project"
      elif [[ "$installed_fw" != "$shipped_fw" ]]; then
        echo "  project drift:        ahead or custom ($installed_fw)"
      else
        echo "  project drift:        up to date"
      fi
    else
      echo "  framework (project):  unknown (no .wp/VERSION)"
      echo "  project drift:        run: npx waypoint-skills update --project"
    fi
    if has_in_progress_missions "$PROJECT_ROOT"; then
      echo "  active missions:      in progress ($(list_in_progress_instances "$PROJECT_ROOT" | tr '\n' ' '))"
      echo "  update advice:        pause missions before --project, or use --force"
    else
      echo "  active missions:      none in progress"
    fi
  else
    echo "  framework (project):  (no .wp/ — bootstrap with /wp or waypoint bootstrap)"
  fi

  echo ""
  echo "Toolkit installs:"
  for p in $(resolve_platforms); do
    install_mode="$(detect_install_mode "$p" "$SCOPE")"
    echo "  ${p} (${SCOPE}): mode=${install_mode}"
  done
}

PLATFORMS="$(resolve_platforms)"

if [[ "$CHECK_ONLY" == true ]]; then
  print_version_report
  exit 0
fi

# Detect copy mode from existing install when not explicitly set
if [[ "$MODE" == "symlink" ]]; then
  first_p="$(echo "$PLATFORMS" | head -1)"
  detected_mode="$(detect_install_mode "$first_p" "$SCOPE")"
  if [[ "$detected_mode" == "copy" ]]; then
    MODE="copy"
    log "detected copy-mode install; updating with copy"
  fi
fi

UPDATED=()
while IFS= read -r p; do
  [[ -z "$p" ]] && continue
  base="$(update_platform "$p" "$SCOPE" "$MODE" "$REPO_ROOT")"
  UPDATED+=("$p → $base")
done <<< "$PLATFORMS"

if [[ "$PROJECT" == true ]]; then
  if [[ ! -d "${PROJECT_ROOT}/.wp" ]]; then
    die "no .wp/ in ${PROJECT_ROOT} — run: npx waypoint-skills bootstrap"
  fi
  if has_in_progress_missions "$PROJECT_ROOT" && [[ "$FORCE" != true ]]; then
  die "missions in progress ($(list_in_progress_instances "$PROJECT_ROOT" | tr '\n' ' ')). Pause first, or use --force"
  fi
  bash "${SCRIPT_DIR}/migrate.sh" "$PROJECT_ROOT" "$REPO_ROOT"
  refresh_project_framework "$PROJECT_ROOT" "$REPO_ROOT"
fi

cat <<EOF

✅ Waypoint Skills updated (scope=${SCOPE}, mode=${MODE}${PROJECT:+, project framework refreshed})

$(printf '  %s\n' "${UPDATED[@]}")

Check drift:  npx waypoint-skills update --check
Project only: npx waypoint-skills update --project

EOF
