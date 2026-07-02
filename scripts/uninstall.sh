#!/usr/bin/env bash
# Remove Waypoint Skills symlinks from AI assistant config.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

SCOPE="global"
PLATFORM="auto"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --platform) PLATFORM="$2"; shift 2 ;;
    --global) SCOPE="global"; shift ;;
    --local) SCOPE="local"; shift ;;
    -h|--help)
      echo "Usage: uninstall.sh [--platform NAME|auto|all] [--global|--local]"
      exit 0
      ;;
    *) die "Unknown option: $1" ;;
  esac
done

command -v jq >/dev/null 2>&1 || die "jq required"

case "$PLATFORM" in
  auto) PLATFORMS="$(detect_installed_platforms)" ;;
  all) PLATFORMS="$(list_platforms)" ;;
  *) PLATFORMS="$PLATFORM" ;;
esac

while IFS= read -r p; do
  [[ -z "$p" ]] && continue
  uninstall_platform "$p" "$SCOPE" || warn "skip $p (not installed?)"
done <<< "$PLATFORMS"

log "done"
