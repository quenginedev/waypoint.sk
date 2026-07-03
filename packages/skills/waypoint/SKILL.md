---
name: waypoint
description: >-
  Install and manage Waypoint Skills across AI assistants (Cursor, Claude, Codex,
  Antigravity, Copilot). Use when user asks to install waypoint.sk, bootstrap wp
  framework, run waypoint doctor, or verify skills installation.
---

# Waypoint Skills (install skill)

Install [waypoint.sk](https://github.com/quenginedev/waypoint.sk) into any supported AI assistant.

## Supported platforms

Cursor, Claude Code, Codex, Antigravity, GitHub Copilot, Gemini CLI — see `docs/PLATFORMS.md`.

## Install (agent executes)

**Recommended — full framework (skills + agents + rules + hooks):**

```bash
npx waypoint-skills install -y
npx waypoint-skills install --platform cursor --global
npx waypoint-skills install --platform claude --global
```

**Skills only** via [skills CLI](https://skills.sh):

```bash
npx skills add quenginedev/waypoint.sk -g -y
npx skills add quenginedev/waypoint.sk --skill wp --skill ponytail -g -y
npx skills add quenginedev/waypoint.sk --list
```

**From git clone or curl:**

```bash
git clone https://github.com/quenginedev/waypoint.sk.git
cd waypoint.sk && npx waypoint-skills install -y

curl -fsSL https://raw.githubusercontent.com/quenginedev/waypoint.sk/main/scripts/install.sh | bash -s -- --platform auto --global
```

## Bootstrap wp in cwd git project

```bash
npx waypoint-skills bootstrap
npx waypoint-skills bootstrap --mid api-payments
```

Then: `/wp [objective]` or `wp: list`

## Verify

```bash
npx waypoint-skills doctor
npx waypoint-skills status --platform cursor --global
npx waypoint-skills instances
```

## Manifest

`manifest.json` — platforms, skills (`wp`, `caveman`, `ponytail`, `waypoint`, taste skills), agents, rules.

## Flow reference

`docs/WAYPOINT-FLOW.md`
