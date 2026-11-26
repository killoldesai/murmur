// Checks every out/*.mp4 with ffprobe and extracts start / middle / end frames to out/preview/.
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const out = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'out');
const prev = path.join(out, 'preview');
fs.mkdirSync(prev, { recursive: true });
const files = fs.readdirSync(out).filter((f) => f.endsWith('.mp4')).sort();
let ok = true;
for (const f of files) {
  const file = path.join(out, f);
  const j = JSON.parse(execFileSync('ffprobe', ['-v', 'error', '-show_streams', '-show_format', '-of', 'json', file]).toString());
  const v = j.streams.find((s) => s.codec_type === 'video');
  const a = j.streams.find((s) => s.codec_type === 'audio');
  const dur = Number(j.format.duration);
  const line = `${f}: ${v.codec_name} ${v.width}x${v.height} ${v.r_frame_rate} ${v.pix_fmt} | audio ${a ? `${a.codec_name} ${a.channels}ch ${a.sample_rate}Hz` : 'NONE'} | ${dur.toFixed(2)} s | ${(Number(j.format.size) / 1e6).toFixed(1)} MB`;
  const good = v.width === 1080 && v.height === 1920 && v.codec_name === 'h264' && v.pix_fmt === 'yuv420p' && a && a.codec_name === 'aac' && a.channels === 2 && dur >= 15 && dur <= 24;
  if (!good) ok = false;
  console.log((good ? 'OK   ' : 'FAIL ') + line);
  const id = f.replace('.mp4', '');
  for (const [name, t] of [['start', 1.0], ['middle', dur / 2], ['end', dur - 0.6]]) {
    execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-ss', String(t), '-i', file, '-frames:v', '1', path.join(prev, `${id}-${name}.png`)]);
  }
}
process.exit(ok ? 0 : 1);
