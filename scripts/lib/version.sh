#!/usr/bin/env bash
# Waypoint Skills — version and migration helpers
set -euo pipefail

# shellcheck source=common.sh
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

manifest_framework_version() {
  jq -r '.framework_version // .version // "0.0.0"' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

manifest_package_version() {
  jq -r '.version // "0.0.0"' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

# Read framework version from project .wp/ (VERSION file or first instance mission_control)
read_project_framework_version() {
  local project_root="${1:-.}"
  local v=""

  if [[ -f "${project_root}/.wp/VERSION" ]]; then
    v="$(tr -d '[:space:]' < "${project_root}/.wp/VERSION")"
    [[ -n "$v" ]] && echo "$v" && return 0
  fi

  local mc
  for mc in "${project_root}/.wp/instances/"*/mission_control.md; do
    [[ -f "$mc" ]] || continue
    v="$(grep -E '^\*\*framework_version:\*\*' "$mc" 2>/dev/null | head -1 | sed 's/.*\*\* //' | tr -d '[:space:]')"
    [[ -n "$v" ]] && echo "$v" && return 0
  done

  # Legacy flat layout
  if [[ -f "${project_root}/.wp/mission_control.md" ]]; then
    v="$(grep -E '^\*\*framework_version:\*\*' "${project_root}/.wp/mission_control.md" 2>/dev/null | head -1 | sed 's/.*\*\* //' | tr -d '[:space:]')"
    [[ -n "$v" ]] && echo "$v" && return 0
  fi

  echo ""
}

write_project_framework_version() {
  local project_root="$1" version="$2"
  mkdir -p "${project_root}/.wp"
  printf '%s\n' "$version" > "${project_root}/.wp/VERSION"
}

# semver-ish compare: returns 0 if v1 < v2, 1 if v1 >= v2
version_lt() {
  local v1="$1" v2="$2"
  [[ "$(printf '%s\n%s\n' "$v1" "$v2" | sort -V | head -1)" == "$v1" && "$v1" != "$v2" ]]
}

# True if any instance has an in-progress task (active_plan.md)
has_in_progress_missions() {
  local project_root="${1:-.}"
  local plan
  for plan in "${project_root}/.wp/instances/"*/active_plan.md; do
    [[ -f "$plan" ]] || continue
    if grep -qiE 'in_progress|in progress' "$plan" 2>/dev/null; then
      return 0
    fi
  done
  return 1
}

list_in_progress_instances() {
  local project_root="${1:-.}"
  local plan mid
  for plan in "${project_root}/.wp/instances/"*/active_plan.md; do
    [[ -f "$plan" ]] || continue
    if grep -qiE 'in_progress|in progress' "$plan" 2>/dev/null; then
      mid="$(basename "$(dirname "$plan")")"
      echo "$mid"
    fi
  done
}

# Detect install mode for a platform path (symlink vs copy) by sampling wp skill
detect_install_mode() {
  local platform="$1" scope="${2:-global}"
  local base skills_dir wp_path
  base="$(resolve_install_base "$platform" "$scope")"
  skills_dir="$(platform_config "$platform" skills)"
  wp_path="${base}/${skills_dir}/wp"
  if [[ -L "$wp_path" ]]; then
    echo "symlink"
  elif [[ -d "$wp_path" ]]; then
    echo "copy"
  else
    echo "missing"
  fi
}

# Find global toolkit wp skill version from SKILL.md frontmatter if present
read_toolkit_wp_version() {
  local platform="${1:-cursor}" scope="${2:-global}"
  local base skills_dir skill_md v
  base="$(resolve_install_base "$platform" "$scope")"
  skills_dir="$(platform_config "$platform" skills)"
  skill_md="${base}/${skills_dir}/wp/SKILL.md"
  [[ -f "$skill_md" ]] || return 1
  v="$(grep -E '^version:' "$skill_md" 2>/dev/null | head -1 | sed 's/version:[[:space:]]*//' | tr -d '"' | tr -d '[:space:]')"
  [[ -n "$v" ]] && echo "$v"
}
