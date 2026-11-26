// Bundles once, then renders stills or MP4s.
//   node tools/render-all.mjs                 -> all 8 silent reels to out/<id>.mp4
//   node tools/render-all.mjs --vo            -> all 8 voiced reels to out/<id>-vo.mp4
//   node tools/render-all.mjs r1a r2b         -> only those
//   node tools/render-all.mjs --stills [ids]  -> stills at every scene boundary to out/stills/
import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';
import { bundle } from '@remotion/bundler';
import { selectComposition, renderMedia, renderStill } from '@remotion/renderer';
import { FPS } from '../src/config.js';
import { buildTimeline } from '../src/timeline.js';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const stills = args.includes('--stills');
const ALL = ['r1a', 'r1b', 'r2a', 'r2b', 'r4a', 'r4b', 'r5a', 'r5b'];
const ids = args.filter((a) => !a.startsWith('--'));
const extra = (args.find((a) => a.startsWith('--frames=')) || '').replace('--frames=', '').split(',').filter(Boolean).map(Number);
const list = ids.length ? ids : args.includes('--vo') ? ALL.map((i) => i + '-vo') : ALL;

const serveUrl = await bundle({ entryPoint: path.join(root, 'src', 'index.js') });
const outDir = path.join(root, 'out');
fs.mkdirSync(path.join(outDir, 'stills'), { recursive: true });

for (const id of list) {
  const composition = await selectComposition({ serveUrl, id });
  if (stills) {
    const reel = id.slice(0, 2);
    const tl = buildTimeline(reel, id[2], id.endsWith('-vo'));
    const frames = new Set(extra);
    if (!extra.length) {
    for (const { start: a, end: b } of tl.scenes) {
      frames.add(Math.round(a * FPS) + 20);
      frames.add(Math.round(((a + b) / 2) * FPS));
      frames.add(Math.round(b * FPS) - 2);
    }
    }
    for (const frame of [...frames].sort((x, y) => x - y)) {
      const output = path.join(outDir, 'stills', `${id}-${String(frame).padStart(4, '0')}.png`);
      await renderStill({ composition, serveUrl, output, frame });
      console.log('still', output);
    }
  } else {
    const outputLocation = path.join(outDir, `${id}.mp4`);
    const t0 = Date.now();
    await renderMedia({
      composition, serveUrl, outputLocation,
      codec: 'h264', crf: 16, pixelFormat: 'yuv420p', colorSpace: 'bt709', audioCodec: 'aac', audioBitrate: '192k',
      onProgress: ({ progress }) => { if (Math.round(progress * 100) % 25 === 0) process.stdout.write(`\r${id} ${Math.round(progress * 100)}%   `); },
    });
    console.log(`\n${id} done in ${Math.round((Date.now() - t0) / 1000)} s`);
  }
}
