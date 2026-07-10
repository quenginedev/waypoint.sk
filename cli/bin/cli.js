#!/usr/bin/env node

/**
 * Waypoint Skills CLI
 *
 * Usage:
 *   npx waypoint-skills install [--platform auto] [--global|--local] [-y]
 *   npx waypoint-skills update [--platform auto] [--project] [--check] [--force]
 *   npx waypoint-skills migrate
 *   npx waypoint-skills doctor
 *   npx waypoint-skills detect
 *   npx waypoint-skills bootstrap [--mid ID]
 *   npx waypoint-skills status
 *   npx waypoint-skills uninstall
 *
 * Skills-only (via Vercel skills CLI):
 *   npx skills add quenginedev/waypoint.sk -g -y
 */

import { readFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { repoRoot, waypointScript, installScript } from './lib/paths.mjs';

const __dirname = dirname(fileURLToPath(import.meta.url));

const HELP = `Waypoint Skills CLI — multi-platform agentic skills (wp, agents, rules, hooks)

Usage:
  waypoint-skills install [options]   Install skills, agents, rules, hooks
  waypoint-skills update [options]      Update toolkit; optional --project for .wp/ shell
  waypoint-skills migrate             Run framework migrations in current project
  waypoint-skills uninstall [options] Remove symlinks/copies
  waypoint-skills detect              Show detected AI assistants
  waypoint-skills doctor              Check prerequisites
  waypoint-skills status [options]    Verify installed packages
  waypoint-skills bootstrap [options] Bootstrap .wp/ in current git project
  waypoint-skills instances           List wp instances
  waypoint-skills instance --mid ID   Show instance state

Install options (passed to install.sh):
  --platform NAME   cursor | claude | codex | antigravity | copilot | gemini_cli | auto | all
  --global          User-level config (default)
  --local           Project-level config
  --copy            Copy files instead of symlinking
  --from PATH|URL   Source repo path or git URL
  -y, --yes         Non-interactive (alias: --platform auto --global)

Skills-only install (no agents/rules):
  npx skills add quenginedev/waypoint.sk -g -y
  npx skills add quenginedev/waypoint.sk --skill wp --skill ponytail -g -y

Docs: https://github.com/quenginedev/waypoint.sk
`;

function version() {
  const pkg = JSON.parse(readFileSync(join(repoRoot(), 'package.json'), 'utf8'));
  console.log(pkg.version);
}

function runBash(scriptPath, args = []) {
  const result = spawnSync('bash', [scriptPath, ...args], {
    cwd: repoRoot(),
    stdio: 'inherit',
    env: process.env,
  });
  process.exit(result.status ?? 1);
}

function normalizeInstallArgs(args) {
  const out = [...args];
  if (out.includes('-y') || out.includes('--yes')) {
    for (const flag of ['-y', '--yes']) {
      const i = out.indexOf(flag);
      if (i !== -1) out.splice(i, 1);
    }
    if (!out.includes('--platform')) {
      out.push('--platform', 'auto');
    }
    if (!out.includes('--global') && !out.includes('--local')) {
      out.push('--global');
    }
  }
  return out;
}

async function main() {
  const args = process.argv.slice(2);
  const command = args[0];

  if (!command || command === '--help' || command === '-h' || command === 'help') {
    console.log(HELP);
    process.exit(0);
  }

  if (command === '--version' || command === '-v' || command === 'version') {
    version();
    process.exit(0);
  }

  switch (command) {
    case 'install':
      runBash(installScript(), normalizeInstallArgs(args.slice(1)));
      break;
    case 'update':
      runBash(join(repoRoot(), 'scripts/update.sh'), args.slice(1));
      break;
    case 'migrate':
      runBash(join(repoRoot(), 'scripts/migrate.sh'), [process.cwd(), repoRoot()]);
      break;
    case 'uninstall':
      runBash(join(repoRoot(), 'scripts/uninstall.sh'), args.slice(1));
      break;
    case 'detect':
      runBash(join(repoRoot(), 'scripts/detect-platform.sh'), args.slice(1));
      break;
    case 'doctor':
    case 'status':
    case 'bootstrap':
    case 'check-update':
    case 'instances':
    case 'instance':
    case 'mission-bootstrap':
    case 'mission-list':
    case 'mission-status':
      runBash(waypointScript(), args);
      break;
    default:
      console.error(`Unknown command: ${command}\n\nRun: npx waypoint-skills --help`);
      process.exit(1);
  }
}

main().catch((err) => {
  console.error(err?.message || err);
  process.exit(1);
});
