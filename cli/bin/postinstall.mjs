/**
 * Best-effort chmod for bash scripts after npm install.
 * Non-fatal — install still works via `node cli/bin/cli.js`.
 */
import { chmodSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { repoRoot } from './lib/paths.mjs';

const scripts = [
  'scripts/waypoint',
  'scripts/install.sh',
  'scripts/update.sh',
  'scripts/migrate.sh',
  'scripts/uninstall.sh',
  'scripts/detect-platform.sh',
];

for (const rel of scripts) {
  const path = join(repoRoot(), rel);
  if (existsSync(path)) {
    try {
      chmodSync(path, 0o755);
    } catch {
      // ignore on platforms without chmod semantics
    }
  }
}
