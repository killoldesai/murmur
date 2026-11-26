// Generates an original music bed plus sound effects for each reel (48 kHz, stereo, 16-bit WAV).
// Everything is synthesised here; no samples or third-party audio.
// Usage: node tools/make-audio.mjs   -> public/audio/r1.wav, r2.wav, r4.wav, r5.wav
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync, spawnSync } from 'node:child_process';
import { CUES, CUES_VO, DURATION_S } from '../src/config.js';
import { buildTimeline, mapCue } from '../src/timeline.js';

// Voiced mix: bed and sfx levels relative to the voice, duck depth, loudness target.
const MIX = { bedGain: 0.35, sfxGain: 0.45, duckDb: 10, lufs: -16, truePeak: -1.5 };

const SR = 48000;
const here = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.join(here, '..', 'public', 'audio');
fs.mkdirSync(outDir, { recursive: true });

function rng(seed) { let s = seed >>> 0; return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296 * 2 - 1; }; }

function render(cues, seed, dur = DURATION_S, mix = null) {
  const n = Math.round(dur * SR);
  const L = new Float32Array(n), R = new Float32Array(n);
  const SL = new Float32Array(n), SRt = new Float32Array(n);
  const addS = (i, l, r) => { if (i >= 0 && i < n) { SL[i] += l; SRt[i] += r; } };
  const noise = rng(seed);
  const add = (i, l, r) => { if (i >= 0 && i < n) { L[i] += l; R[i] += r; } };

  // Pad: Am - F - C - G, 4 beats each at 96 bpm, detuned in stereo.
  const beat = 60 / 96, bar = beat * 4;
  const chords = [[110, 164.81, 220, 261.63], [87.31, 130.81, 174.61, 220], [130.81, 196, 261.63, 329.63], [98, 146.83, 196, 246.94]];
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const ci = Math.floor(t / bar) % 4, local = t % bar;
    const env = Math.min(1, local / 0.35) * Math.min(1, (bar - local) / 0.35);
    let l = 0, r = 0;
    for (const f of chords[ci]) {
      l += Math.sin(2 * Math.PI * f * t) + 0.3 * Math.sin(2 * Math.PI * 2 * f * t);
      r += Math.sin(2 * Math.PI * (f + 0.6) * t) + 0.3 * Math.sin(2 * Math.PI * 2 * (f + 0.6) * t);
    }
    // slow swell so the bed breathes with the pulse
    const swell = 0.75 + 0.25 * Math.sin(2 * Math.PI * t / beat - Math.PI / 2);
    add(i, l * 0.018 * env * swell, r * 0.018 * env * swell);
  }
  // Pulse: soft kick on every beat, light hat on the off-beats.
  for (let b = 0; b * beat < dur; b++) {
    const s0 = Math.round(b * beat * SR);
    let ph = 0;
    for (let k = 0; k < SR * 0.25; k++) {
      const t = k / SR;
      const f = 50 + 70 * Math.exp(-t / 0.03);
      ph += 2 * Math.PI * f / SR;
      const v = Math.sin(ph) * Math.exp(-t / 0.12) * 0.22;
      add(s0 + k, v, v);
    }
    const h0 = Math.round((b + 0.5) * beat * SR);
    let prev = 0;
    for (let k = 0; k < SR * 0.03; k++) {
      const x = noise(); const hp = x - prev; prev = x;
      const v = hp * Math.exp(-k / SR / 0.008) * 0.025;
      add(h0 + k, v * 0.8, v);
    }
  }

  const sfx = {
    pop(s0) { let ph = 0; for (let k = 0; k < SR * 0.12; k++) { const t = k / SR; const f = 350 + 550 * Math.exp(-t / 0.025); ph += 2 * Math.PI * f / SR; const v = Math.sin(ph) * Math.exp(-t / 0.04) * 0.3; addS(s0 + k, v, v); } },
    click(s0) { for (let k = 0; k < SR * 0.03; k++) { const t = k / SR; const v = (noise() * Math.exp(-t / 0.002) * 0.5 + Math.sin(2 * Math.PI * 2200 * t) * Math.exp(-t / 0.008)) * 0.28; addS(s0 + k, v, v); } },
    tick(s0) { for (let k = 0; k < SR * 0.02; k++) { const t = k / SR; const v = Math.sin(2 * Math.PI * 2800 * t) * Math.exp(-t / 0.004) * 0.1; addS(s0 + k, v, v); } },
    key(s0) { let prev = 0; for (let k = 0; k < SR * 0.025; k++) { const t = k / SR; const x = noise(); const hp = x - prev; prev = x; const v = (hp * 0.6 + Math.sin(2 * Math.PI * 1500 * t)) * Math.exp(-t / 0.005) * 0.13; addS(s0 + k, v, v); } },
    whoosh(s0) {
      const d = 0.6, len = Math.round(SR * d); let lp = 0;
      for (let k = 0; k < len; k++) {
        const u = k / len; const fc = 300 + 3700 * Math.sin(Math.PI * u) ** 2;
        const a = 1 - Math.exp(-2 * Math.PI * fc / SR); lp += a * (noise() - lp);
        const v = lp * Math.sin(Math.PI * u) ** 2 * 0.5;
        addS(s0 + k, v * (1 - u), v * u);
      }
    },
    chime(s0) { for (let k = 0; k < SR * 0.9; k++) { const t = k / SR; const e = Math.exp(-t / 0.25) * Math.min(1, t / 0.004); const v = (Math.sin(2 * Math.PI * 1046.5 * t) + 0.6 * Math.sin(2 * Math.PI * 1568 * t)) * e * 0.12; addS(s0 + k, v, v); } },
    rewind(s0) { let ph = 0; for (let k = 0; k < SR * 1.1; k++) { const t = k / SR; const f = 1200 * Math.exp(-t / 0.45) + 150 + 40 * Math.sin(2 * Math.PI * 14 * t); ph += 2 * Math.PI * f / SR; const v = Math.sin(ph) * Math.sin(Math.PI * t / 1.1) * 0.12; addS(s0 + k, v, v); } },
  };
  for (const [t, kind] of cues) sfx[kind](Math.round(t * SR));

  const fade = (t) => Math.min(1, t / 0.15) * Math.min(1, (dur - t) / 1.2);
  if (!mix) {
    // Silent cut: bed + sfx, soft clip, normalise to -1 dBFS peak.
    let peak = 0;
    for (let i = 0; i < n; i++) {
      const g = fade(i / SR);
      L[i] = Math.tanh((L[i] + SL[i]) * g * 1.2); R[i] = Math.tanh((R[i] + SRt[i]) * g * 1.2);
      peak = Math.max(peak, Math.abs(L[i]), Math.abs(R[i]));
    }
    return wav(L, R, 0.89 / (peak || 1));
  }
  // Voiced cut: bed ducked under the voice, sfx kept low, voice on top. Loudness is set later by ffmpeg.
  const active = new Uint8Array(n);
  const V = new Float32Array(n);
  for (const v of mix.voice) {
    const s0 = Math.round(v.start * SR);
    for (let k = 0; k < v.samples.length; k++) if (s0 + k < n) { V[s0 + k] += v.samples[k]; active[s0 + k] = 1; }
  }
  const duck = Math.pow(10, -mix.duckDb / 20);
  const aAtt = 1 - Math.exp(-1 / (0.06 * SR)), aRel = 1 - Math.exp(-1 / (0.25 * SR));
  // Look ahead 60 ms so the bed is already down when the first word lands.
  const look = Math.round(0.06 * SR);
  let g = 1;
  const outL = new Float32Array(n), outR = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    const target = active[Math.min(n - 1, i + look)] || active[i] ? duck : 1;
    g += (target - g) * (target < g ? aAtt : aRel);
    const f = fade(i / SR);
    outL[i] = (L[i] * mix.bedGain * g + SL[i] * mix.sfxGain) * f + V[i] * mix.voiceGain;
    outR[i] = (R[i] * mix.bedGain * g + SRt[i] * mix.sfxGain) * f + V[i] * mix.voiceGain;
  }
  let peak = 0;
  for (let i = 0; i < n; i++) peak = Math.max(peak, Math.abs(outL[i]), Math.abs(outR[i]));
  return wav(outL, outR, Math.min(1, 0.7 / (peak || 1)));
}

function wav(L, R, norm) {
  const n = L.length;
  const buf = Buffer.alloc(44 + n * 4);
  buf.write('RIFF', 0); buf.writeUInt32LE(36 + n * 4, 4); buf.write('WAVE', 8);
  buf.write('fmt ', 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(2, 22);
  buf.writeUInt32LE(SR, 24); buf.writeUInt32LE(SR * 4, 28); buf.writeUInt16LE(4, 32); buf.writeUInt16LE(16, 34);
  buf.write('data', 36); buf.writeUInt32LE(n * 4, 40);
  for (let i = 0; i < n; i++) {
    buf.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(L[i] * norm * 32767))), 44 + i * 4);
    buf.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(R[i] * norm * 32767))), 46 + i * 4);
  }
  return buf;
}

// Reads a mono 16-bit PCM WAV (as written by tools/make-vo.mjs) into floats.
function readMono(file) {
  const b = fs.readFileSync(file);
  let p = 12;
  while (p < b.length) {
    const id = b.toString('ascii', p, p + 4), size = b.readUInt32LE(p + 4);
    if (id === 'data') {
      const out = new Float32Array(size / 2);
      for (let i = 0; i < out.length; i++) out[i] = b.readInt16LE(p + 8 + i * 2) / 32768;
      return out;
    }
    p += 8 + size + (size % 2);
  }
  throw new Error('no data chunk in ' + file);
}

// Optional reel filter: node tools/make-audio.mjs r5
const only = process.argv.slice(2);
const want = (id) => !only.length || only.includes(id);

// Silent cuts (storyboard timing, 20 s).
Object.entries(CUES).forEach(([id, cues], k) => {
  if (!want(id)) return;
  const file = path.join(outDir, `${id}.wav`);
  fs.writeFileSync(file, render(cues, 1234 + k));
  console.log('wrote', file);
});

// Voiced cuts: one mix per variant (hook lines differ), then two-pass loudnorm to MIX.lufs.
const pub = path.join(here, '..', 'public');
Object.entries(CUES).forEach(([reel, cues], k) => {
  if (!want(reel)) return;
  for (const variant of ['a', 'b']) {
    const tl = buildTimeline(reel, variant, true);
    const mapped = (CUES_VO[reel] || cues).map(([t, kind]) => [mapCue(tl, t), kind]);
    const voice = tl.lines.map((l) => ({ start: l.start, samples: readMono(path.join(pub, l.file)) }));
    const raw = path.join(outDir, `${reel}${variant}-vo-raw.wav`);
    fs.writeFileSync(raw, render(mapped, 1234 + k, tl.duration, { voice, bedGain: MIX.bedGain, sfxGain: MIX.sfxGain, voiceGain: 1, duckDb: MIX.duckDb }));
    const out = path.join(outDir, `${reel}${variant}-vo.wav`);
    const ln = `loudnorm=I=${MIX.lufs}:TP=${MIX.truePeak}:LRA=11`;
    const err = spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', raw, '-af', `${ln}:print_format=json`, '-f', 'null', '-'], { encoding: 'utf8' }).stderr;
    const j = JSON.parse(lastJson(err));
    execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', raw, '-af',
      `${ln}:measured_I=${j.input_i}:measured_TP=${j.input_tp}:measured_LRA=${j.input_lra}:measured_thresh=${j.input_thresh}:offset=${j.target_offset}:linear=true`,
      '-ar', '48000', '-ac', '2', '-c:a', 'pcm_s16le', out]);
    fs.unlinkSync(raw);
    console.log('wrote', out, `${tl.duration.toFixed(2)} s`);
  }
});

function lastJson(text) {
  const i = text.lastIndexOf('{'), j = text.lastIndexOf('}');
  return text.slice(i, j + 1);
}