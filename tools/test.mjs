// Runs tools/check.sh with the Godot that the build uses.
import { spawnSync } from 'node:child_process'; import path from 'node:path'; import { engine } from './engine.mjs';
process.exit(spawnSync('sh', [path.join(import.meta.dirname, 'check.sh')], { stdio: 'inherit', env: { ...process.env, GODOT: await engine() } }).status ?? 1);
