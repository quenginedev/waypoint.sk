#!/usr/bin/env bash
# Waypoint Skills — shared install helpers
set -euo pipefail

WAYPOINT_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

expand_path() {
  local p="$1"
  if [[ "$p" == "~/"* ]]; then
    echo "${HOME}${p#\~}"
  elif [[ "$p" == "~" ]]; then
    echo "${HOME}"
  else
    echo "$p"
  fi
}

log() { printf 'waypoint: %s\n' "$*"; }
warn() { printf 'waypoint: WARN: %s\n' "$*" >&2; }
die() { printf 'waypoint: ERROR: %s\n' "$*" >&2; exit 1; }

platform_config() {
  local platform="$1" key="$2"
  jq -r --arg p "$platform" --arg k "$key" '.platforms[$p][$k] // empty' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

list_platforms() {
  jq -r '.platforms | keys[]' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

detect_installed_platforms() {
  local p detected=()
  for p in $(list_platforms); do
  local gb lb
  gb="$(platform_config "$p" global_base)"
  lb="$(platform_config "$p" local_base)"
  if [[ -n "$gb" && "$gb" != "null" ]]; then
    gb="$(expand_path "$gb")"
    [[ -d "$gb" ]] && detected+=("$p") && continue
  fi
  if [[ -n "$lb" && "$lb" != "null" && -d "$(expand_path "$lb")" ]]; then
    detected+=("$p")
  fi
  done
  printf '%s\n' "${detected[@]}"
}

resolve_install_base() {
  local platform="$1" scope="${2:-global}"
  local base
  case "$scope" in
    global)
      base="$(platform_config "$platform" global_base)"
      [[ -n "$base" && "$base" != "null" ]] || die "Platform $platform has no global install path"
      ;;
    local)
      base="$(platform_config "$platform" local_base)"
      [[ -n "$base" && "$base" != "null" ]] || die "Platform $platform has no local install path"
      if [[ "$base" != .* ]]; then
        die "local base must be relative: $base"
      fi
      base="$(pwd)/${base#./}"
      ;;
    *)
      die "Unknown scope: $scope (use global or local)"
      ;;
  esac
  expand_path "$base"
}

link_or_copy() {
  local src="$1" dest="$2" mode="${3:-symlink}"
  link_or_copy_inner "$src" "$dest" "$mode" "skip"
}

# Force overwrite on update (remove stale symlink/copy, reinstall)
link_or_copy_force() {
  local src="$1" dest="$2" mode="${3:-symlink}"
  link_or_copy_inner "$src" "$dest" "$mode" "force"
}

link_or_copy_inner() {
  local src="$1" dest="$2" mode="${3:-symlink}" policy="${4:-skip}"
  mkdir -p "$(dirname "$dest")"
  if [[ -e "$dest" || -L "$dest" ]]; then
    local src_real dest_real
    src_real="$(readlink -f "$src" 2>/dev/null || realpath "$src" 2>/dev/null || echo "$src")"
    dest_real="$(readlink -f "$dest" 2>/dev/null || realpath "$dest" 2>/dev/null || echo "$dest")"
    if [[ "$dest_real" == "$src_real" ]]; then
      return 0
    fi
    if [[ "$policy" == "force" ]]; then
      rm -rf "$dest"
    else
      warn "exists, skipping: $dest"
      return 0
    fi
  fi
  case "$mode" in
    symlink) ln -s "$src" "$dest" ;;
    copy) cp -R "$src" "$dest" ;;
    *) die "unknown mode: $mode" ;;
  esac
}

install_file() {
  local src="$1" dest="$2"
  install_file_inner "$src" "$dest" "skip"
}

install_file_force() {
  local src="$1" dest="$2"
  install_file_inner "$src" "$dest" "force"
}

install_file_inner() {
  local src="$1" dest="$2" policy="${3:-skip}"
  mkdir -p "$(dirname "$dest")"
  if [[ -f "$dest" ]]; then
    if [[ "$policy" == "force" ]]; then
      cp "$src" "$dest"
    else
      warn "exists, skipping: $dest"
    fi
  else
    cp "$src" "$dest"
  fi
}

read_manifest_skills() {
  jq -r '.packages.skills[]' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

read_manifest_agents() {
  jq -r '.packages.agents[]' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

read_manifest_rules() {
  jq -r '.packages.rules[]' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

read_manifest_hooks() {
  jq -r '.packages.hook_templates[]' "${WAYPOINT_REPO_ROOT}/manifest.json"
}

install_platform() {
  local platform="$1" scope="$2" mode="$3" repo_root="$4"
  local base skills_dir agents_dir rules_dir hooks_dir rules_ext

  base="$(resolve_install_base "$platform" "$scope")"
  skills_dir="$(platform_config "$platform" skills)"
  agents_dir="$(platform_config "$platform" agents)"
  rules_dir="$(platform_config "$platform" rules)"
  hooks_dir="$(platform_config "$platform" hook_templates)"
  rules_ext="$(platform_config "$platform" rules_ext)"
  [[ -z "$rules_ext" || "$rules_ext" == "null" ]] && rules_ext=".mdc"

  local label
  label="$(platform_config "$platform" label)"
  log "install platform=$platform ($label) scope=$scope base=$base mode=$mode"

  if [[ -n "$skills_dir" && "$skills_dir" != "null" ]]; then
    mkdir -p "${base}/${skills_dir}"
    for skill in $(read_manifest_skills); do
      link_or_copy "${repo_root}/packages/skills/${skill}" "${base}/${skills_dir}/${skill}" "$mode"
      log "  skill: ${skill}"
    done
  fi

  if [[ -n "$agents_dir" && "$agents_dir" != "null" ]]; then
    mkdir -p "${base}/${agents_dir}"
    for agent in $(read_manifest_agents); do
      link_or_copy "${repo_root}/packages/agents/${agent}.md" "${base}/${agents_dir}/${agent}.md" "$mode"
      log "  agent: ${agent}"
    done
  fi

  if [[ -n "$rules_dir" && "$rules_dir" != "null" ]]; then
    mkdir -p "${base}/${rules_dir}"
    for rule in $(read_manifest_rules); do
      local src_ext=".mdc" dest_ext="$rules_ext"
      if [[ "$platform" == "antigravity" ]]; then
        install_file "${repo_root}/packages/rules/${rule}.mdc" "${base}/${rules_dir}/${rule}${dest_ext}"
      else
        link_or_copy "${repo_root}/packages/rules/${rule}${src_ext}" "${base}/${rules_dir}/${rule}${dest_ext}" "$mode"
      fi
      log "  rule: ${rule}"
    done
  fi

  if [[ -n "$hooks_dir" && "$hooks_dir" != "null" ]]; then
    mkdir -p "${base}/${hooks_dir}"
    for hook in $(read_manifest_hooks); do
      install_file "${repo_root}/packages/hooks/templates/${hook}" "${base}/${hooks_dir}/${hook}"
      chmod +x "${base}/${hooks_dir}/${hook}" 2>/dev/null || true
      log "  hook: ${hook}"
    done
  fi

  echo "$base"
}

uninstall_platform() {
  local platform="$1" scope="$2"
  local base skills_dir agents_dir rules_dir hooks_dir rules_ext

  base="$(resolve_install_base "$platform" "$scope")"
  skills_dir="$(platform_config "$platform" skills)"
  agents_dir="$(platform_config "$platform" agents)"
  rules_dir="$(platform_config "$platform" rules)"
  hooks_dir="$(platform_config "$platform" hook_templates)"
  rules_ext="$(platform_config "$platform" rules_ext)"
  [[ -z "$rules_ext" || "$rules_ext" == "null" ]] && rules_ext=".mdc"

  log "uninstall platform=$platform scope=$scope base=$base"

  remove_target() {
    local path="$1"
    if [[ -L "$path" ]]; then
      rm -f "$path"
      log "  removed: $path"
    elif [[ -e "$path" ]]; then
      warn "  not a symlink, manual remove: $path"
    fi
  }

  if [[ -n "$skills_dir" && "$skills_dir" != "null" ]]; then
    for skill in $(read_manifest_skills); do
      remove_target "${base}/${skills_dir}/${skill}"
    done
  fi

  if [[ -n "$agents_dir" && "$agents_dir" != "null" ]]; then
    for agent in $(read_manifest_agents); do
      remove_target "${base}/${agents_dir}/${agent}.md"
    done
  fi

  if [[ -n "$rules_dir" && "$rules_dir" != "null" ]]; then
    for rule in $(read_manifest_rules); do
      remove_target "${base}/${rules_dir}/${rule}${rules_ext}"
    done
  fi
}

update_platform() {
  local platform="$1" scope="$2" mode="$3" repo_root="$4"
  local base skills_dir agents_dir rules_dir hooks_dir rules_ext

  base="$(resolve_install_base "$platform" "$scope")"
  skills_dir="$(platform_config "$platform" skills)"
  agents_dir="$(platform_config "$platform" agents)"
  rules_dir="$(platform_config "$platform" rules)"
  hooks_dir="$(platform_config "$platform" hook_templates)"
  rules_ext="$(platform_config "$platform" rules_ext)"
  [[ -z "$rules_ext" || "$rules_ext" == "null" ]] && rules_ext=".mdc"

  local label
  label="$(platform_config "$platform" label)"
  log "update platform=$platform ($label) scope=$scope base=$base mode=$mode"

  if [[ -n "$skills_dir" && "$skills_dir" != "null" ]]; then
    mkdir -p "${base}/${skills_dir}"
    for skill in $(read_manifest_skills); do
      link_or_copy_force "${repo_root}/packages/skills/${skill}" "${base}/${skills_dir}/${skill}" "$mode"
      log "  skill: ${skill}"
    done
  fi

  if [[ -n "$agents_dir" && "$agents_dir" != "null" ]]; then
    mkdir -p "${base}/${agents_dir}"
    for agent in $(read_manifest_agents); do
      link_or_copy_force "${repo_root}/packages/agents/${agent}.md" "${base}/${agents_dir}/${agent}.md" "$mode"
      log "  agent: ${agent}"
    done
  fi

  if [[ -n "$rules_dir" && "$rules_dir" != "null" ]]; then
    mkdir -p "${base}/${rules_dir}"
    for rule in $(read_manifest_rules); do
      local src_ext=".mdc" dest_ext="$rules_ext"
      if [[ "$platform" == "antigravity" ]]; then
        install_file_force "${repo_root}/packages/rules/${rule}.mdc" "${base}/${rules_dir}/${rule}${dest_ext}"
      else
        link_or_copy_force "${repo_root}/packages/rules/${rule}${src_ext}" "${base}/${rules_dir}/${rule}${dest_ext}" "$mode"
      fi
      log "  rule: ${rule}"
    done
  fi

  if [[ -n "$hooks_dir" && "$hooks_dir" != "null" ]]; then
    mkdir -p "${base}/${hooks_dir}"
    for hook in $(read_manifest_hooks); do
      install_file_force "${repo_root}/packages/hooks/templates/${hook}" "${base}/${hooks_dir}/${hook}"
      chmod +x "${base}/${hooks_dir}/${hook}" 2>/dev/null || true
      log "  hook: ${hook}"
    done
  fi

  echo "$base"
}

# Refresh .wp/ framework shell only — never touches instances/
refresh_project_framework() {
  local project_root="$1" repo_root="$2"
  local fw_version
  fw_version="$(jq -r '.framework_version // .version' "${repo_root}/manifest.json")"

  mkdir -p "${project_root}/.wp"/{agents,skills,hooks}

  install_file_force "${repo_root}/packages/agents/orchestrator.md" "${project_root}/.wp/agents/orchestrator.md"
  install_file_force "${repo_root}/packages/skills/wp/caveman-wire.md" "${project_root}/.wp/skills/caveman-wire.md"

  local index_tpl="${repo_root}/packages/skills/wp/templates/_index.md"
  if [[ -f "$index_tpl" ]]; then
    install_file_force "$index_tpl" "${project_root}/.wp/skills/_index.md"
  fi

  for hook in $(read_manifest_hooks); do
    install_file_force "${repo_root}/packages/hooks/templates/${hook}" "${project_root}/.wp/hooks/${hook}"
    chmod +x "${project_root}/.wp/hooks/${hook}" 2>/dev/null || true
  done

  printf '%s\n' "$fw_version" > "${project_root}/.wp/VERSION"
  log "refreshed framework shell (v${fw_version})"
}
