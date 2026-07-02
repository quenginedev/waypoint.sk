# Platform install paths

**Waypoint Skills** (`waypoint.sk`) installs the same `packages/` into each assistant's native config layout.

Run detection:

```bash
./scripts/detect-platform.sh
```

## Install commands

```bash
./scripts/install.sh --platform auto --global    # detected assistants
./scripts/install.sh --platform all --global     # every supported platform
./scripts/install.sh --platform claude --global  # one platform
./scripts/install.sh --platform cursor --local   # project-only (Cursor)
```

## Paths by platform

### Cursor

| Scope | Base | Skills | Agents | Rules | Hooks |
|-------|------|--------|--------|-------|-------|
| Global | `~/.cursor/` | `skills/` | `agents/` | `rules/*.mdc` | `hooks/templates/` |
| Local | `.cursor/` | same | same | same | same |

Subagents via Task tool. Rules use `.mdc` format.

### Claude Code

| Scope | Base | Skills | Agents |
|-------|------|--------|--------|
| Global | `~/.claude/` | `skills/` | `agents/` |
| Local | `.claude/` | `skills/` | `agents/` |

Skills become slash commands from folder name (e.g. `wp` → `/wp`). Restart session after first install.

### OpenAI Codex

| Scope | Base | Skills |
|-------|------|--------|
| Global | `~/.codex/` | `skills/` |
| Local | `.codex/` | `skills/` |

Skills only in current Codex CLI layout. Agents/rules installed on platforms that support them.

### Google Antigravity

| Scope | Base | Skills | Rules |
|-------|------|--------|-------|
| Global | `~/.gemini/antigravity/` | `skills/` | — |
| Local | `.agent/` | `skills/` | `rules/*.md` |

Also compatible with `~/.agents/skills/` on some Antigravity builds — run `detect-platform.sh`.

Optional: merge orchestrator instructions into `~/.gemini/GEMINI.md` or `.agent/rules/` manually.

### GitHub Copilot / VS Code

| Scope | Base | Skills |
|-------|------|--------|
| Local | `.github/` | `skills/` |

Project-scoped skills per Copilot agent-skills standard.

### Gemini CLI

| Scope | Base | Skills |
|-------|------|--------|
| Global | `~/.gemini/` | `skills/` |
| Local | `.gemini/` | `skills/` |

## What every platform gets

| Package | Installed when |
|---------|----------------|
| `wp` | All platforms (skills dir exists) |
| `caveman`, `ponytail`, `waypoint` | All platforms |
| `wp-router`, `orchestrator`, `worker`, `validator`, … | Cursor, Claude Code |
| `adversarial-context-isolation`, `serial-git-enforcement` | Cursor, Antigravity (rules) |
| Hook templates | Cursor only |

## After install

1. Restart your assistant session (or reload window)
2. Verify: ask "What skills are available?" or run `/skills` (Claude Code)
3. In a git repo: `/wp [objective]` or `./scripts/waypoint bootstrap`

## Environment overrides

| Variable | Effect |
|----------|--------|
| `CURSOR_CONFIG_DIR` | Cursor global base instead of `~/.cursor` |
| `CLAUDE_CONFIG_DIR` | Claude global base instead of `~/.claude` |
