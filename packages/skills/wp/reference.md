# wp Reference

Authoritative bootstrap lives in [SKILL.md](SKILL.md). Part of **Waypoint Skills** (repo: `waypoint.sk`).

**Framework version:** 1.3.0 (multi-instance + git worktrees)

## Phase 0 — Host Detection

Run once per session before bootstrap (see SKILL.md). Cache `host` for all lifecycle commands in that session.

| `host` | Detection |
|--------|-----------|
| `cursor` | `${project_root}/.cursor/` **or** `~/.cursor/` exists |
| `claude-code` | otherwise |

### Path lookup (resolve at runtime)

Expand `~` to `$HOME`. Paths relative to `project_root` unless prefixed with `~`.

| Key | `cursor` | `claude-code` | Fallback (first existing) |
|-----|----------|---------------|---------------------------|
| `ponytail_path` | `~/.cursor/skills/ponytail/SKILL.md` | `.claude/skills/ponytail/SKILL.md` | `.wp/skills/ponytail.md` |
| `caveman_path` | `~/.cursor/skills/caveman/SKILL.md` | `.claude/skills/caveman/SKILL.md` | `.wp/skills/caveman-wire.md` |
| `verification_hooks_glob` | `~/.cursor/hooks/verification-checkpoint-*.sh` | `.claude/hooks/verification-checkpoint-*.sh` | skip if none |
| `orchestrator_agent` | `~/.cursor/agents/orchestrator.md` | `.claude/agents/orchestrator.md` | `.wp/agents/orchestrator.md` |
| `worker_agent` | `~/.cursor/agents/worker.md` | `.claude/agents/worker.md` | `.wp/agents/worker.md` |
| `validator_agent` | `~/.cursor/agents/validator.md` | `.claude/agents/validator.md` | `.wp/agents/validator.md` |
| `toolkit_wp_skill` | `~/.cursor/skills/wp/SKILL.md` | `.claude/skills/wp/SKILL.md` | — |

Optional paths: if missing on disk, skip silently. Mandatory agent defs: seed `.wp/agents/orchestrator.md` in Phase 1e.

### Delegation by host

| `host` | Mechanism | Task depth from router |
|--------|-----------|------------------------|
| `cursor` | Task tool: wp→orchestrator; orchestrator→worker\|validator\|explore\|shell | 1 hop (router only) |
| `claude-code` | same as cursor | 1 hop (router only) |

Worker Observe: inline Read/Grep/Glob/Shell only — no worker→explore/shell nesting. Scope phase: no Task→explore/shell from orchestrator.

Background (`bg: yes`): **both hosts** on new instance starts. `bg: no` for `resume`, `--foreground`, or active negotiation.

**Fallback (Task unavailable):** persona-switch — read `.wp/agents/*.md` as roles; handoffs in `wp_root/handoffs/`.

## Directory Layout (v1.3)

```
.wp/
├── VERSION                   # framework_version (toolkit compares on update --check)
├── registry.md
├── agents/orchestrator.md
├── skills/{_index.md,caveman-wire.md}
├── hooks/{run-assertions.sh,mission-worktree-bootstrap.sh}
├── archive/<mid>-YYYY-MM-DD-HHMM/
└── instances/
    └── <mid>/
        ├── instance_meta.md
        ├── mission_profile.md
        ├── validation_contract.md
        ├── active_plan.md
        ├── mission_control.md
        └── handoffs/
```

## Phase 1 — Bootstrap Templates

### registry.md

```markdown
# Mission Registry

| mid | objective | phase | pause | worktree_root | updated |
|-----|-----------|-------|-------|---------------|---------|
| default | | Scope | no | [project_root] | [ISO date] |
```

Update row on instance bootstrap, phase change, pause/resume, abort (remove row).

### instance_meta.md

```markdown
# Instance Meta

**mid:** [id]
**framework_version:** 1.3.0
**project_root:** [absolute path to git repo]
**worktree_root:** [absolute path — code edits happen here]
**branch:** mission/[mid] | main (default)
**worktree_parent:** [path or —]
**provisioned_at:** [ISO date]
```

For `default` or `--no-worktree`: `worktree_root` equals `project_root`, `branch: —`.

### mission_profile.md

```markdown
# Mission Profile

**mid:** [id]
**Objective:**

**Success definition:**

## In scope

-

## Out of scope

-

## Technical boundaries
- **Allowed paths:**
- **Forbidden paths:**

## Constraints

- **Implementation:** ponytail full (reuse before write; YAGNI; shortest diff)
- **Inter-agent comms:** caveman wire (see `.wp/skills/caveman-wire.md`)
- **Code root:** [worktree_root from instance_meta.md]

## Open questions

-
```

### validation_contract.md

```markdown
# Validation Contract

**mid:** [id]
**Status:** draft
**Approved:** no

## Assertions

| ID | Behavior (implementation-agnostic) | Verification method |
|----|-----------------------------------|---------------------|
| A-01 | | |

## Approval

Set `Approved: yes` only after user confirms with `approve contract` or equivalent.
```

### active_plan.md

```markdown
# Active Plan

**mid:** [id]
**Status:** current task — | blocked — no

## Tasks

### Task 1: [title]
- **Status:** pending
- **Assertions:** A-01
- **Dependencies:** none
- **Done when:**

## Plan Changelog

| Date | Change | Reason |
|------|--------|--------|
```

### mission_control.md

```markdown
# Mission Control

**framework_version:** 1.3.0
**mid:** [id]
**bootstrapped_at:** [ISO date]
**orchestrator_source:** [resolve(host, orchestrator_agent) at bootstrap]
**Mission:** [from mission_profile.md objective]
**worktree_root:** [from instance_meta.md]
**Started:** [ISO date]
**Last updated:** [ISO date]
**Pause:** inactive

## Dashboard

| Metric | Value |
|--------|-------|
| Tasks complete | 0 / 0 |
| Feature completion | 0% |
| Cumulative tokens (known) | 0 |
| Validation follow-up tasks | 0 |
| Current task | — |
| Blocked | no |

## Validation Follow-ups

| Task ID | Created | Reason | Source report |
|---------|---------|--------|---------------|

## Token / Caching Log

| Date | Agent | Session notes | Tokens | Caching notes |
|------|-------|---------------|--------|---------------|

## Ledger

Append-only event log (newest at bottom).
```

### skills/_index.md

Seed at bootstrap. Agent resolves full skill paths via Phase 0 lookup when reading; template uses placeholders:

```markdown
# Mission Skills Index

Mandatory for all mission agents:

| Skill | Path | Use |
|-------|------|-----|
| caveman-wire | .wp/skills/caveman-wire.md | Inter-agent handoffs, reports, ledger |
| caveman (full) | [resolve(host, caveman_path)] | Style reference |
| ponytail (full) | [resolve(host, ponytail_path)] | Worker implementation; orchestrator planning |
```

After bootstrap, agents call `resolve(host, …)` — do not assume paths in the seeded file are final if host paths differ.

## Legacy Migration (v1.2 → v1.3)

Run once when flat files exist at `.wp/` root.

**Rename first:** if `.missions/` exists and `.wp/` does not, `mv .missions .wp` and update `.gitignore` (see SKILL.md §1b2).

```bash
set -euo pipefail
MID=default
INST=".wp/instances/$MID"
LEGACY_PROFILE=".wp/mission_profile.md"

[[ -f "$LEGACY_PROFILE" && ! -d "$INST" ]] || exit 0

mkdir -p "$INST/handoffs"
for f in mission_profile validation_contract active_plan mission_control; do
  [[ -f ".wp/${f}.md" ]] && mv ".wp/${f}.md" "$INST/"
done
[[ -d .wp/handoffs ]] && mv .wp/handoffs/* "$INST/handoffs/" 2>/dev/null || true
rmdir .wp/handoffs 2>/dev/null || true

# instance_meta for default (no worktree)
PROJECT_ROOT="$(pwd)"
cat >"$INST/instance_meta.md" <<EOF
# Instance Meta

**mid:** default
**framework_version:** 1.3.0
**project_root:** ${PROJECT_ROOT}
**worktree_root:** ${PROJECT_ROOT}
**branch:** —
**worktree_parent:** —
**provisioned_at:** $(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF

# Bump framework version in control file
sed -i.bak 's/framework_version:.*/framework_version:** 1.3.0/' "$INST/mission_control.md" 2>/dev/null \
  || sed -i '' 's/framework_version:.*/framework_version:** 1.3.0/' "$INST/mission_control.md"
rm -f "$INST/mission_control.md.bak"

echo "Migrated legacy .wp/ → instances/default/"
```

Then seed or update `registry.md` with the `default` row.

## Worktree Policy

| mid | Worktree | Code edits in |
|-----|----------|---------------|
| `default` | none (unless user overrides) | `project_root` |
| any other `@id` | `../<ProjectName>-missions/<mid>/` | `worktree_root` |
| `--no-worktree` | none | `project_root` |

Worktree bootstrap:

```bash
.wp/hooks/mission-worktree-bootstrap.sh \
  --project-root "$(pwd)" \
  --mid "$MID" \
  --meta-out ".wp/instances/$MID/instance_meta.md"
```

The script symlinks `.wp` from project root into the worktree so instance state stays centralized.

**gitignore** (recommend on first worktree):

```bash
PN="$(basename "$(pwd)")"
grep -qxF "${PN}-missions/" .gitignore 2>/dev/null || echo "${PN}-missions/" >> .gitignore
```

## gitignore Rules

```bash
grep -qxF '.wp/' .gitignore 2>/dev/null || echo '.wp/' >> .gitignore
```

## Objective Extraction Examples

| User input | mid | Objective |
|------------|-----|-----------|
| `/wp add checkout emails` | default | `add checkout emails` |
| `/wp @api-payments add Stripe webhooks` | api-payments | `add Stripe webhooks` |
| `wp: --id=web-ui checkout page` | web-ui | `checkout page` |
| `wp: @api status` | api | lifecycle → status |
| `wp: list` | — | lifecycle → list |
| `wp: resume @api-payments` | api-payments | lifecycle → resume |

## Phase Detection (full, per instance)

| Signal | Phase |
|--------|-------|
| `Pause: active` in `wp_root/mission_control.md` | Paused |
| mission_profile Objective empty | Scope |
| Profile filled; contract Approved: no | Contract |
| Approved: yes; no ### Task sections | Plan |
| One task in_progress; no handoff for it | Delegation |
| feature_[ID]_log.md or validation_[ID]_report.md for current task | Negotiation |
| All tasks complete | Complete |

## Resume Summary Template

```markdown
## Mission resumed — [Phase] (@[mid])

**Objective:** [from mission_profile.md]
**Instance:** [mid]
**Worktree:** [worktree_root]
**Framework:** v[framework_version]
**Last activity:** [from ledger or active_plan changelog]
**Current task:** [N — title] ([status])
**Gate:** [CLEAR | BLOCK | pending | —]
**Next:** [single concrete action]

[Phase-appropriate content — do NOT restart Scope unless user pivoted]
```

## Scope Phase — First Reply Template

```markdown
## Scope Phase — [objective summary] (@[mid])

Framework initialized (or resumed at **[phase]**).
Worktree: [worktree_root]

To define scope before we write a validation contract:

1. [Success definition]
2. [Non-goals / out of scope]
3. [Constraints — stack, timeline, forbidden approaches]

**Draft scope** (edit as needed):
- In scope: …
- Out of scope: …
- Allowed paths: …
- Forbidden paths: …
```

## Empty Objective Help

```markdown
## Mission — needs objective

Provide: `wp: [@id] [what you want built or fixed]`

**Lifecycle commands:**
- `wp: list` — all active instances
- `wp: status` — all instances (or `wp: @id status`)
- `wp: resume [@id]` — continue instance
- `wp: pause [@id]` — halt instance loop
- `wp: abort [@id]` — archive instance
- `wp: pivot: [new objective]` — change direction within instance

**Parallel missions:** use distinct `@id` per chat tab; each non-default id gets its own git worktree.
```

## Multi-Instance Status Dashboard

```markdown
## Mission Registry

| mid | phase | pause | objective | worktree |
|-----|-------|-------|-----------|----------|
| default | Delegation | no | … | [project root] |
| api-payments | Contract | no | … | …/HerbalTech-missions/api-payments |
```

## orchestrator.md Missing

1. Copy from `resolve(host, orchestrator_agent)` if present on disk
2. Else copy from `packages/agents/orchestrator.md` into `.wp/agents/orchestrator.md`
3. **Both hosts:** Task → orchestrator with hand-off payload (`deleg: task`)
4. **Fallback (Task unavailable):** Read `.wp/agents/orchestrator.md` and adopt Orchestrator persona inline (`deleg: persona-switch`)

## Verification Hooks (optional)

Resolve `verification_hooks_glob` for `host`. If matches exist, offer to copy into project (user may decline):

| File (typical) | Purpose |
|----------------|---------|
| `verification-checkpoint-on-handoff.sh` | Gate at worker handoff |
| `verification-checkpoint-on-validation-report.sh` | Gate at validation report |
| `verification-checkpoint-gate-plan.sh` | Gate at plan approval |
| `lib/verification-checkpoint-common.sh` | Shared lib |

**`cursor` source dir:** dirname of first glob match under `~/.cursor/hooks/`  
**`claude-code` source dir:** `${project_root}/.claude/hooks/` or first glob match

If no files match, skip silently.

Project-local runner: `.wp/hooks/run-assertions.sh`

## Archive on abort (per instance)

```bash
MID="api-payments"
ARCHIVE=".wp/archive/${MID}-$(date +%Y-%m-%d-%H%M)"
INST=".wp/instances/${MID}"

mkdir -p "$ARCHIVE"
mv "$INST" "$ARCHIVE/"

# Optional: remove worktree (confirm with user first)
# META worktree path from archived instance_meta.md
# git worktree remove "$WORKTREE_PATH"
# git branch -D "mission/${MID}"  # only if merged/abandoned

# Remove row from registry.md
```

Framework shell (`agents/`, `skills/`, `hooks/`, `registry.md`) stays in place.

## Updates (v1.3+)

Three layers — never conflate:

| Layer | Path | Update |
|-------|------|--------|
| Toolkit | `resolve(host, toolkit_wp_skill)` parent dir; host agents/rules dirs | `npx waypoint-skills update` |
| Framework shell | `.wp/agents`, `.wp/hooks`, `.wp/skills`, `.wp/VERSION` | `npx waypoint-skills update --project` |
| Instance state | `.wp/instances/<mid>/` | `npx waypoint-skills migrate` only |

- Bootstrap seeds framework shell once (`cp` if missing); does not overwrite on repeat `/wp`.
- `--project` blocks when `active_plan.md` has `in_progress` tasks unless `--force`.
- `wp: update` → `--check`; `wp: update --yes` → `--project` when safe.
- Migrations live in `scripts/migrations/` (idempotent; e.g. `1.2.0-to-1.3.0.sh`).

## Subagent Return Format (caveman wire)

```markdown
## Subagent Summary
role: worker|validator|explore|shell
mid: [id]
status: complete|blocked|partial
artifacts: [paths under wp_root]
gate: CLEAR|BLOCK|—
block: [none|one line]
worktree: [path if worker]
```

## Ponytail in Mission

| Phase | Ponytail rule |
|-------|---------------|
| Scope | Ask: feature need exist? defer speculative work |
| Plan | Fewest tasks; no scaffolding "for later" |
| Worker | Full ladder in **worktree_root** |
| Validator | Reject over-engineered tests that shape to implementation |

Worker handoff `skip:` field documents YAGNI deferrals.

## Host Portability Smoke Test

Run after changing delegation or path lookup logic. Objective: trivial no-op mission; inspect **actual** tool sequence — do not trust spec alone.

```text
wp: @test-mission say hello
```

### Expected signals

| Check | `cursor` | `claude-code` |
|-------|----------|---------------|
| Phase 0 | `host: cursor` in wire/handoff | `host: claude-code` |
| Bootstrap | `.wp/instances/test-mission/` created | same |
| Routing | Task → orchestrator (1 hop from router) | same |
| `bg` in wire | `bg: yes` on new instance | `bg: yes` on new instance |
| `deleg` in wire | `task` | `task` |
| Scope phase | Orchestrator must **not** Task→explore/shell before Scope reply | same |
| Worker phase | Task → worker; worker must **not** Task→explore/shell | same |
| Nesting depth | ≤3 Task hops total (wp→orch, orch→worker, orch→validator) | same |

### Cursor validation script

```bash
# Host detection
test -d .cursor || test -d "$HOME/.cursor" && echo host=cursor || echo host=claude-code

# After wp: @test-mission say hello — confirm:
test -d .wp/instances/test-mission
grep -q 'host: cursor' .wp/instances/test-mission/handoffs/*.md 2>/dev/null || true
# Transcript: exactly one Task from router (orchestrator) before Scope reply (manual review)
```

### Claude Code validation

After `wp: @test-mission say hello`, confirm transcript shows exactly one Task from router (orchestrator) before Scope reply; orchestrator must not chain Task→explore during Scope. When Delegation runs, Task → worker is allowed; worker turn must use inline reads only.

Clean up: `wp: abort @test-mission` (confirm) or remove `.wp/instances/test-mission/` manually between hosts.
