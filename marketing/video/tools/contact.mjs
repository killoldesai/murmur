// Contact sheet of stills for review: node tools/contact.mjs <prefix> [cols]
// Reads out/stills/<prefix>-*.png, writes out/stills/sheet-<prefix>.png
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const dir = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'out', process.argv[4] || 'stills');
const prefix = process.argv[2];
const cols = Number(process.argv[3] || 5);
const files = fs.readdirSync(dir).filter((f) => f.startsWith(prefix) && !f.startsWith('sheet') && f.endsWith('.png')).sort();
const w = 324, h = 576;
const inputs = files.flatMap((f) => ['-i', path.join(dir, f)]);
const scaled = files.map((_, i) => `[${i}:v]scale=${w}:${h}[v${i}]`).join(';');
const layout = files.map((_, i) => `${(i % cols) * w}_${Math.floor(i / cols) * h}`).join('|');
const filter = `${scaled};${files.map((_, i) => `[v${i}]`).join('')}xstack=inputs=${files.length}:layout=${layout}:fill=black`;
const out = path.join(dir, `sheet-${prefix}.png`);
execFileSync('ffmpeg', ['-y', '-loglevel', 'error', ...inputs, '-filter_complex', filter, '-frames:v', '1', out]);
console.log(out);
