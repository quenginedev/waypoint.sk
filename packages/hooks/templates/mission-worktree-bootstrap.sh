#!/usr/bin/env bash
# Provision a git worktree for a mission instance (v1.3).
# Copy to: .wp/hooks/mission-worktree-bootstrap.sh (chmod +x)
#
# Usage:
#   mission-worktree-bootstrap.sh --project-root /path/to/repo --mid api-payments \
#     [--meta-out .wp/instances/api-payments/instance_meta.md]
set -euo pipefail

PROJECT_ROOT=""
MID=""
META_OUT=""

usage() {
  echo "Usage: $0 --project-root PATH --mid ID [--meta-out PATH]" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project-root) PROJECT_ROOT="$2"; shift 2 ;;
    --mid) MID="$2"; shift 2 ;;
    --meta-out) META_OUT="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Unknown arg: $1" >&2; usage ;;
  esac
done

[[ -n "$PROJECT_ROOT" && -n "$MID" ]] || usage

if [[ ! "$MID" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
  echo "Invalid mid: $MID (use lowercase [a-z0-9-]+)" >&2
  exit 1
fi

if [[ "$MID" == "default" ]]; then
  echo "default mid uses project_root; no worktree created" >&2
  exit 0
fi

if ! git -C "$PROJECT_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
  echo "Not a git repo: $PROJECT_ROOT" >&2
  exit 1
fi

PROJECT_NAME="$(basename "$PROJECT_ROOT")"
WORKTREE_PARENT="$(dirname "$PROJECT_ROOT")/${PROJECT_NAME}-missions"
WORKTREE_PATH="${WORKTREE_PARENT}/${MID}"
BRANCH="mission/${MID}"
ISO_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

mkdir -p "$WORKTREE_PARENT"

if [[ -d "$WORKTREE_PATH" ]]; then
  echo "Worktree exists: $WORKTREE_PATH"
else
  if git -C "$PROJECT_ROOT" show-ref --verify --quiet "refs/heads/${BRANCH}"; then
    git -C "$PROJECT_ROOT" worktree add "$WORKTREE_PATH" "$BRANCH"
  else
    git -C "$PROJECT_ROOT" worktree add -b "$BRANCH" "$WORKTREE_PATH" HEAD
  fi
  echo "Created worktree: $WORKTREE_PATH (branch $BRANCH)"
fi

# Symlink shared wp framework into worktree (agents, skills, hooks, registry, instances)
WP_LINK="${WORKTREE_PATH}/.wp"
if [[ ! -e "$WP_LINK" ]]; then
  ln -s "${PROJECT_ROOT}/.wp" "$WP_LINK"
  echo "Linked .wp → project root"
fi

if [[ -n "$META_OUT" ]]; then
  mkdir -p "$(dirname "$META_OUT")"
  cat >"$META_OUT" <<EOF
# Instance Meta

**mid:** ${MID}
**framework_version:** 1.3.0
**project_root:** ${PROJECT_ROOT}
**worktree_root:** ${WORKTREE_PATH}
**branch:** ${BRANCH}
**worktree_parent:** ${WORKTREE_PARENT}
**provisioned_at:** ${ISO_DATE}
EOF
  echo "Wrote $META_OUT"
fi

echo "WORKTREE_ROOT=${WORKTREE_PATH}"
