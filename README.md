# Waypoint Skills

**Multi-platform agentic skills** for AI-powered assistants — Cursor, Claude Code, Codex, Antigravity, Copilot, and others. One GitHub URL installs the **wp** framework (skills, agents, rules, hooks) into whatever assistant you use.

Repo: **waypoint.sk** · Display name: **Waypoint Skills**

## Quick install

Replace `YOUR_USER` with your GitHub org/user:

```bash
# Auto-detect installed assistants and install globally
curl -fsSL https://raw.githubusercontent.com/YOUR_USER/waypoint.sk/main/scripts/install.sh | bash -s -- --platform auto --global

# Or clone and install
git clone https://github.com/YOUR_USER/waypoint.sk.git
cd waypoint.sk
./scripts/detect-platform.sh
./scripts/install.sh --platform auto --global
```

**Single platform:**

```bash
./scripts/install.sh --platform claude --global
./scripts/install.sh --platform cursor --local
./scripts/install.sh --platform antigravity --global
./scripts/install.sh --platform codex --global
./scripts/install.sh --platform all --global
```

## Supported platforms

| Platform | Global skills | Local skills | Agents | Rules | Hooks |
|----------|---------------|--------------|--------|-------|-------|
| **Cursor** | `~/.cursor/skills/` | `.cursor/skills/` | ✓ | ✓ `.mdc` | ✓ |
| **Claude Code** | `~/.claude/skills/` | `.claude/skills/` | ✓ | — | — |
| **Codex** | `~/.codex/skills/` | `.codex/skills/` | — | — | — |
| **Antigravity** | `~/.gemini/antigravity/skills/` | `.agent/skills/` | — | ✓ | — |
| **Copilot** | — | `.github/skills/` | — | — | — |
| **Gemini CLI** | `~/.gemini/skills/` | `.gemini/skills/` | — | — | — |

See [docs/PLATFORMS.md](docs/PLATFORMS.md) for paths and notes per assistant.

## Packages

| Skill | Trigger | Purpose |
|-------|---------|---------|
| **wp** | `/wp`, `wp:` | Bootstrap `.wp/`, route to orchestrator |
| **caveman** | `caveman mode` | Compressed inter-agent communication |
| **ponytail** | `ponytail`, `yagni` | Minimal implementation ladder |
| **waypoint** | install, doctor | Install and manage Waypoint Skills |

| Agent | Role |
|-------|------|
| **wp-router** | Bootstrap + router only |
| **orchestrator** | Scope → contract → plan → delegate loop |
| **worker** | Single-task implementation in git worktree |
| **validator** | Adversarial assertion verification |

Flow diagrams: [docs/WAYPOINT-FLOW.md](docs/WAYPOINT-FLOW.md)

## Agent-callable CLI

```bash
./scripts/waypoint doctor
./scripts/waypoint status --platform cursor --global
./scripts/waypoint bootstrap
./scripts/waypoint bootstrap --mid api-payments
./scripts/waypoint instances
./scripts/waypoint instance --mid default
./scripts/detect-platform.sh
```

## Start work (any supported assistant)

After install, open any git project:

```
/wp implement user authentication with JWT
/wp @api-payments add Stripe webhooks
wp: list
wp: status
wp: resume @api-payments
```

Non-default `@id` instances get an isolated git worktree at `../<ProjectName>-missions/<mid>/`.

## Repository layout

```
waypoint.sk/
├── manifest.json           # platforms + package list
├── packages/
│   ├── skills/             # wp, caveman, ponytail, waypoint
│   ├── agents/             # wp-router, orchestrator, worker, …
│   ├── rules/
│   └── hooks/templates/
├── scripts/
│   ├── install.sh
│   ├── detect-platform.sh
│   └── waypoint
└── docs/
    ├── PLATFORMS.md
    └── WAYPOINT-FLOW.md
```

## How it uses your agentic system

Waypoint Skills **extends** the assistant you already have — it does not replace it:

1. **Skills** (`SKILL.md`) — open standard; drop-in per platform skills directory
2. **Agents** — subagent personas where the platform supports them (Cursor, Claude Code)
3. **Rules** — workspace policies (Cursor `.mdc`, Antigravity `.agent/rules/`)
4. **Hooks** — templates for Cursor; shell scripts usable anywhere
5. **Scripts** — `waypoint` CLI for install, doctor, bootstrap

The **wp** router bootstraps per-project `.wp/` state; workers edit in isolated worktrees; validators verify against user-approved contracts.

## Uninstall

```bash
./scripts/uninstall.sh --platform auto --global
```

## Framework version

**1.3.0** — multi-instance namespacing + git worktrees per `@mid`.

## License

MIT — see individual skill frontmatter where specified.
