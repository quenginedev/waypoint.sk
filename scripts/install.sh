#!/usr/bin/env bash
# Install Waypoint Skills into AI assistant config (Cursor, Claude, Codex, Antigravity, …)
#
# Usage:
#   ./scripts/install.sh [--platform NAME|auto|all] [--global|--local] [--copy] [--from PATH|URL]
#   curl -fsSL https://raw.githubusercontent.com/USER/waypoint.sk/main/scripts/install.sh | bash -s -- --platform auto --global
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

SCOPE="global"
MODE="symlink"
FROM=""
PLATFORM="auto"
REPO_ROOT=""

usage() {
  cat <<'EOF'
Waypoint Skills installer

Usage: install.sh [options]

Options:
  --platform NAME  cursor | claude | codex | antigravity | copilot | gemini_cli | auto | all
                   auto = install to detected platforms (default)
  --global         User-level config (default)
  --local          Project-level config in current directory
  --copy           Copy files instead of symlinking
  --from PATH      Source repo path or git URL
  -h, --help       Show help

Examples:
  ./scripts/install.sh --platform auto --global
  ./scripts/install.sh --platform claude --global
  ./scripts/install.sh --platform cursor --local --copy
  ./scripts/detect-platform.sh
EOF
  exit "${1:-0}"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --platform) PLATFORM="$2"; shift 2 ;;
    --global) SCOPE="global"; shift ;;
    --local) SCOPE="local"; shift ;;
    --copy) MODE="copy"; shift ;;
    --from) FROM="$2"; shift 2 ;;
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
      detect_installed_platforms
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

PLATFORMS="$(resolve_platforms)"
[[ -n "${PLATFORMS// /}" ]] || die "No platforms to install. Run ./scripts/detect-platform.sh or pass --platform <name>."

INSTALLED=()
while IFS= read -r p; do
  [[ -z "$p" ]] && continue
  base="$(install_platform "$p" "$SCOPE" "$MODE" "$REPO_ROOT")"
  INSTALLED+=("$p → $base")
done <<< "$PLATFORMS"

chmod +x "${REPO_ROOT}/scripts/waypoint" "${REPO_ROOT}/scripts/install.sh" \
  "${REPO_ROOT}/scripts/uninstall.sh" "${REPO_ROOT}/scripts/detect-platform.sh" 2>/dev/null || true

cat <<EOF

✅ Waypoint Skills installed (scope=${SCOPE}, mode=${MODE})

$(printf '  %s\n' "${INSTALLED[@]}")

Skills: wp, caveman, ponytail, waypoint, impeccable, design-taste-frontend, gpt-taste, stitch-design-taste
Trigger: /wp [objective]   or   wp: list | status | resume

CLI:
  npx waypoint-skills install -y
  npx waypoint-skills update
  npx waypoint-skills doctor
  npx waypoint-skills bootstrap

Skills only:
  npx skills add quenginedev/waypoint.sk -g -y

Docs: docs/PLATFORMS.md, docs/WAYPOINT-FLOW.md

EOF
