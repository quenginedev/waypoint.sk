# Platform install paths

**Waypoint Skills** ([quenginedev/waypoint.sk](https://github.com/quenginedev/waypoint.sk)) installs the same `packages/` into each assistant's native config layout.

## Install methods

| Method | What it installs | Command |
|--------|------------------|---------|
| **npx waypoint-skills** (recommended) | Skills + agents + rules + hooks | `npx waypoint-skills install -y` |
| **npx skills** | Skills only | `npx skills add quenginedev/waypoint.sk -g -y` |
| **curl / clone** | Skills + agents + rules + hooks | See [README](../README.md) |

Run detection:

```bash
npx waypoint-skills detect
# or: ./scripts/detect-platform.sh
```

## Install commands

```bash
npx waypoint-skills install -y                      # detected assistants, global
npx waypoint-skills install --platform all --global # every supported platform
npx waypoint-skills install --platform claude --global
npx waypoint-skills install --platform cursor --local

# Skills only (no agents/rules/hooks)
npx skills add quenginedev/waypoint.sk -g -y
npx skills add quenginedev/waypoint.sk --skill wp --skill impeccable -g -y
npx skills add quenginedev/waypoint.sk --list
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

Also compatible with `~/.agents/skills/` on some Antigravity builds — run `detect`.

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
| `impeccable`, `design-taste-frontend`, `gpt-taste`, `stitch-design-taste` | All platforms (via full or skills CLI install) |
| `wp-router`, `orchestrator`, `worker`, `validator`, … | Cursor, Claude Code (waypoint-skills install only) |
| `adversarial-context-isolation`, `serial-git-enforcement` | Cursor, Antigravity (rules; waypoint-skills install only) |
| Hook templates | Cursor only (waypoint-skills install only) |

## Skills CLI discovery

The repo exposes skills at `skills/<name>/SKILL.md` (symlinks to `packages/skills/`). This matches the [Vercel skills CLI](https://github.com/vercel-labs/skills) standard layout so `npx skills add quenginedev/waypoint.sk --list` discovers all bundled skills.

## After install

1. Restart your assistant session (or reload window)
2. Verify: ask "What skills are available?" or run `/skills` (Claude Code)
3. In a git repo: `/wp [objective]` or `npx waypoint-skills bootstrap`

## Environment overrides

| Variable | Effect |
|----------|--------|
| `CURSOR_CONFIG_DIR` | Cursor global base instead of `~/.cursor` |
| `CLAUDE_CONFIG_DIR` | Claude global base instead of `~/.claude` |

## npm publish (maintainers)

```bash
npm publish --access public
```

Package name: `waypoint-skills`. Users install with `npx waypoint-skills install -y`.
