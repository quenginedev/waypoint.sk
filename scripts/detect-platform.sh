#!/usr/bin/env bash
# Detect AI assistant platforms with install paths on this machine.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

command -v jq >/dev/null 2>&1 || die "jq required"

echo "Waypoint Skills — platform detection"
echo ""

printf "%-14s %-8s %-40s %s\n" "PLATFORM" "FOUND?" "GLOBAL" "LOCAL (cwd)"
for p in $(list_platforms); do
  gb="$(platform_config "$p" global_base)"
  lb="$(platform_config "$p" local_base)"
  found="no"
  [[ -n "$gb" && "$gb" != "null" && -d "$(expand_path "$gb")" ]] && found="yes"
  [[ "$found" == "no" && -n "$lb" && "$lb" != "null" && -d "$(expand_path "$lb")" ]] && found="yes"
  label="$(platform_config "$p" label)"
  printf "%-14s %-8s %-40s %s\n" "$p" "$found" "${gb:-—}" "${lb:-—} ($label)"
done

echo ""
installed="$(detect_installed_platforms | tr '\n' ' ')"
if [[ -n "${installed// /}" ]]; then
  echo "Detected: $installed"
  echo "Install all detected: ./scripts/install.sh --platform auto --global"
else
  echo "No platform config dirs found. Install a target assistant first, or use --platform <name>."
fi
