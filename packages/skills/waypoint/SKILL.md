---
name: waypoint
description: >-
  Install and manage Waypoint Skills across AI assistants (Cursor, Claude, Codex,
  Antigravity, Copilot). Use when user asks to install waypoint.sk, bootstrap wp
  framework, run waypoint doctor, or verify skills installation.
---

# Waypoint Skills (install skill)

Install [waypoint.sk](https://github.com/YOUR_USER/waypoint.sk) into any supported AI assistant.

## Supported platforms

Cursor, Claude Code, Codex, Antigravity, GitHub Copilot, Gemini CLI — see `docs/PLATFORMS.md`.

## Install (agent executes)

```bash
REPO="/path/to/waypoint.sk"
"$REPO/scripts/waypoint" detect
"$REPO/scripts/waypoint" install --platform auto --global

# One-liner from GitHub
curl -fsSL https://raw.githubusercontent.com/YOUR_USER/waypoint.sk/main/scripts/install.sh | bash -s -- --platform auto --global
```

## Single platform

```bash
"$REPO/scripts/waypoint" install --platform claude --global
"$REPO/scripts/waypoint" install --platform cursor --local
```

## Bootstrap wp in cwd git project

```bash
"$REPO/scripts/waypoint" bootstrap
"$REPO/scripts/waypoint" bootstrap --mid api-payments
```

Then: `/wp [objective]` or `wp: list`

## Verify

```bash
"$REPO/scripts/waypoint" doctor
"$REPO/scripts/waypoint" status --platform cursor --global
"$REPO/scripts/waypoint" instances
```

## Manifest

`manifest.json` — platforms, skills (`wp`, `caveman`, `ponytail`, `waypoint`), agents, rules.

## Flow reference

`docs/WAYPOINT-FLOW.md`
