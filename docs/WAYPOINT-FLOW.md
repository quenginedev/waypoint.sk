# Waypoint Skills — Flow Reference

**Framework version:** 1.3.0  
**Repo:** waypoint.sk · **Display name:** Waypoint Skills

This document explains how the **wp** skill routes work through bootstrap, orchestration, worker execution, and adversarial validation — including multi-instance git worktree isolation. Works across Cursor, Claude Code, Codex, Antigravity, and other SKILL.md-compatible assistants.

---

## 1. High-Level Architecture

```mermaid
flowchart TB
  subgraph User["User"]
    U["/wp objective"]
    U2["approve scope / contract"]
  end

  subgraph Router["wp Router (skill + agent)"]
    R1["Parse mid + flags"]
    R2["Bootstrap .wp/"]
    R3["Phase detection"]
    R4["Task → Orchestrator"]
  end

  subgraph Instance["Per-instance state (.wp/instances/mid/)"]
    MP["mission_profile.md"]
    VC["validation_contract.md"]
    AP["active_plan.md"]
    MC["mission_control.md"]
    HO["handoffs/"]
  end

  subgraph Agents["Task subagents"]
    O["Orchestrator"]
    W["Worker"]
    V["Validator"]
  end

  subgraph Git["Git isolation"]
    PR["project_root"]
    WT["worktree_root (mid != default)"]
  end

  U --> R1 --> R2 --> R3 --> R4 --> O
  U2 --> O
  O <--> MP & VC & AP & MC
  O -->|Delegation| W
  W -->|handoff| HO
  O -->|Negotiation| V
  V -->|report| HO
  W --> WT
  V --> WT
  PR -.->|default mid| WT
  PR -->|worktree bootstrap| WT
```

---

## 2. Entry Points & Triggers

| Prefix | Example | Result |
|--------|---------|--------|
| `/wp` | `/wp add checkout emails` | `mid=default`, route objective |
| `/wp @id` | `/wp @api-payments Stripe webhooks` | `mid=api-payments`, new worktree |
| `wp:` | `wp: list` | Lifecycle — no orchestrator |
| `run wp:` | `run wp: resume @api` | Resume instance |

**Lifecycle commands** (read-only or control, no orchestrator unless `resume`):

| Command | Action |
|---------|--------|
| `list` | All instances from `registry.md` |
| `status` | Dashboard per instance |
| `pause` | Halt orchestrator loop |
| `abort` | Archive instance |
| `pivot:` | Change direction within `mid` |
| `resume` | Continue at detected phase |

---

## 3. Bootstrap Phase (Router Only)

The **wp** router **never** scopes, plans, or implements. It only provisions environment.

```mermaid
sequenceDiagram
  participant User
  participant Router as wp Router
  participant FS as Filesystem
  participant Git as Git Worktree

  User->>Router: /wp @api-payments obj
  Router->>FS: mkdir .wp/{agents,skills,hooks,instances/api-payments}
  Router->>FS: seed registry, instance_meta, templates
  Router->>FS: copy orchestrator, caveman-wire, hooks
  alt mid != default
    Router->>Git: mission-worktree-bootstrap.sh
    Git-->>Router: worktree_root path
  else mid == default
    Router->>Router: worktree_root = project_root
  end
  Router->>Router: phase detection → Scope
  Router->>Router: Task → Orchestrator (bg)
  Router-->>User: Framework initialized
```

### Directory layout after bootstrap

```
.wp/
├── registry.md                 # all instances
├── agents/orchestrator.md
├── skills/caveman-wire.md
├── hooks/
│   ├── mission-worktree-bootstrap.sh
│   └── run-assertions.sh
└── instances/<mid>/
    ├── instance_meta.md        # worktree_root, branch
    ├── mission_profile.md      # scope
    ├── validation_contract.md  # assertions (user-approved)
    ├── active_plan.md          # serial tasks
    ├── mission_control.md      # ledger, pause, metrics
    └── handoffs/               # wire logs + validation reports
```

---

## 4. Mission Pipeline (Orchestrator)

```mermaid
stateDiagram-v2
  [*] --> Scope
  Scope --> Contract: user approves scope
  Contract --> Plan: user approves contract
  Plan --> Delegation: tasks ready
  Delegation --> Negotiation: worker handoff
  Negotiation --> Delegation: gate CLEAR, next task
  Negotiation --> Plan: gate BLOCK, remediation
  Negotiation --> Contract: revise-contract
  Delegation --> Complete: all tasks done
  Scope --> Paused: pause
  Contract --> Paused: pause
  Plan --> Paused: pause
  Delegation --> Paused: pause
  Negotiation --> Paused: pause
  Paused --> Scope: resume (same phase)
```

### Phase detection signals

| Signal | Phase |
|--------|-------|
| `Pause: active` in mission_control | **Paused** |
| mission_profile objective empty | **Scope** |
| contract `Approved: no` | **Contract** |
| approved; no tasks | **Plan** |
| one task `in_progress`, no handoff | **Delegation** |
| handoff or validation report exists | **Negotiation** |
| all tasks `complete` | **Complete** |

### Approval gates (human-in-the-loop)

1. **Scope exit:** `approve scope` / `scope lgtm`
2. **Contract exit:** `approve contract` / `contract lgtm` → sets `Approved: yes`

**Validation-first:** No application code until contract is approved.

---

## 5. Delegation Loop (Worker → Validator)

```mermaid
sequenceDiagram
  participant O as Orchestrator
  participant W as Worker
  participant V as Validator
  participant WT as worktree_root
  participant HO as handoffs/

  O->>O: read active_plan (T1 in_progress)
  O->>W: Wire Hand-off (mid, assert, bounds, worktree)
  W->>WT: serial-git start checklist
  W->>WT: implement (ponytail full)
  W->>HO: feature_T1_log.md (caveman wire)
  W-->>O: Subagent Summary
  O->>V: validate (same mid + worktree)
  V->>WT: run assertions, scrutiny
  V->>HO: validation_T1_report.md
  V-->>O: gate CLEAR|BLOCK
  alt CLEAR
    O->>O: bookkeeping → T1 complete, T2 in_progress
    O->>W: next task
  else BLOCK
    O->>O: remediation task or contract revise
  end
```

### Agent responsibilities

| Agent | Writes code? | Context |
|-------|--------------|---------|
| **Orchestrator** | No | Artifacts + delegations for one `mid` |
| **Worker** | Yes, in `worktree_root` only | Single task |
| **Validator** | No | Adversarial; different provider family than worker |

### Caveman wire (inter-agent only)

All handoffs use compressed wire format — see `packages/skills/wp/caveman-wire.md`:

- `feature_[ID]_log.md` — worker output
- `validation_[ID]_report.md` — validator gate
- `Subagent Summary` — return to parent

User-facing scope/contract dialogue uses normal prose.

---

## 6. Multi-Instance Concurrency (v1.3)

```mermaid
flowchart LR
  subgraph Project["project_root (git repo)"]
    M[".wp/ (shared, symlinked)"]
    R["registry.md"]
  end

  subgraph WT1["Project-missions/api-payments/"]
    C1["code edits"]
  end

  subgraph WT2["Project-missions/web-ui/"]
    C2["code edits"]
  end

  M --> R
  M --> I1["instances/api-payments/"]
  M --> I2["instances/web-ui/"]
  WT1 -.->|symlink| M
  WT2 -.->|symlink| M
  I1 --> WT1
  I2 --> WT2
```

| Rule | Policy |
|------|--------|
| State | One `wp_root` per `mid` |
| Parallel OK | Different `mid` → different worktrees |
| Parallel blocked | Two workers in same `worktree_root` |
| Validator | Must match worker `mid` + `worktree_root` |

---

## 7. Waypoint Skills Install Flow

```mermaid
flowchart TD
  A["User: GitHub URL or clone"] --> B["scripts/install.sh --platform auto"]
  B --> C{platform?}
  C -->|cursor| D["~/.cursor/skills, agents, rules, hooks"]
  C -->|claude| D2["~/.claude/skills, agents"]
  C -->|codex| D3["~/.codex/skills"]
  C -->|antigravity| D4["~/.gemini/antigravity/skills"]
  B --> F["symlink or copy packages/"]
  F --> G["Assistant discovers skills"]
  G --> H["/wp in any git project"]
  H --> I["waypoint bootstrap optional CLI"]
```

### Agent-callable scripts

| Script | Purpose |
|--------|---------|
| `scripts/waypoint install` | Install to detected or named platform |
| `scripts/waypoint detect` | List platforms on this machine |
| `scripts/waypoint doctor` | Preflight (jq, git, manifest) |
| `scripts/waypoint bootstrap` | Bootstrap `.wp/` in cwd |
| `scripts/waypoint instances` | Read registry |
| `scripts/waypoint instance --mid X` | Instance dashboard |

---

## 8. Mandatory Companion Skills

| Skill | Role |
|-------|------|
| **wp** | Router + bootstrap + lifecycle |
| **waypoint** | Install skill for all platforms |
| **caveman** | Compressed inter-agent comms |
| **ponytail** | Minimal implementation (worker + plan) |

### Workspace rules (where supported)

| Rule | Enforces |
|------|----------|
| `adversarial-context-isolation` | Validator cannot read worker chat |
| `serial-git-enforcement` | One editor per worktree; clean git handoffs |

Installed on Cursor (`.mdc`) and Antigravity (`.agent/rules/`).

---

## 9. Quick Reference — One Mission from Zero

```text
1. curl -fsSL .../install.sh | bash -s -- --global
2. cd my-git-project
3. /wp @feature-x implement user settings page
4. [Scope] approve scope
5. [Contract] approve contract
6. [Plan] orchestrator delegates worker T1…
7. [Negotiation] validator CLEAR → next task
8. wp: status @feature-x
```

---

## 10. Related Files in This Repo

| Path | Contents |
|------|----------|
| `packages/skills/wp/` | wp skill + reference + caveman-wire |
| `packages/agents/` | wp-router, orchestrator, worker, validator |
| `packages/rules/` | isolation + serial-git rules |
| `packages/hooks/templates/` | worktree bootstrap + assertion runner |
| `manifest.json` | Install manifest for scripts |
| `scripts/waypoint` | Agent CLI entry point |
