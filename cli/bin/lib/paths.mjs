import { existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));

/** Package root (works from git clone or node_modules/waypoint-skills). */
export function repoRoot() {
  // cli/bin/lib -> cli/bin -> cli -> root
  const root = join(__dirname, '..', '..', '..');
  if (existsSync(join(root, 'manifest.json'))) return root;

  // Fallback: walk up from cwd (dev monorepo edge case)
  let dir = process.cwd();
  for (let i = 0; i < 8; i += 1) {
    if (existsSync(join(dir, 'manifest.json'))) return dir;
    const parent = dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }

  return root;
}

export function waypointScript() {
  return join(repoRoot(), 'scripts/waypoint');
}

export function installScript() {
  return join(repoRoot(), 'scripts/install.sh');
}
