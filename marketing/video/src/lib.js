// Motion and drawing helpers. Every function is pure in time t (seconds = frame / FPS),
// so each frame is deterministic. Flat style only: solid fills, no gradients, shadows or blur.
import { COLORS as C, END_CARD } from './config.js';
export { C };

// ---------- easing ----------
function bezier(x1, y1, x2, y2) {
  const cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx;
  const cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by;
  const sx = (u) => ((ax * u + bx) * u + cx) * u;
  const sy = (u) => ((ay * u + by) * u + cy) * u;
  return (x) => {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    let lo = 0, hi = 1, u = x;
    for (let i = 0; i < 40; i++) {
      const v = sx(u);
      if (Math.abs(v - x) < 1e-6) break;
      if (v < x) lo = u; else hi = u;
      u = (lo + hi) / 2;
    }
    return sy(u);
  };
}
export const easeOut = bezier(0.2, 0.8, 0.2, 1);       // the design's curve
export const easeInOut = bezier(0.65, 0, 0.35, 1);     // camera moves
export const easeIn = bezier(0.5, 0, 0.75, 0);         // exits
const cursorEase = bezier(0.5, 0, 0.25, 1.07);         // hand-like with a tiny overshoot
export const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
export const lin = (t, a, d) => clamp((t - a) / d);
export const prog = (t, a, d = 0.6) => easeOut(lin(t, a, d));
export const mix = (a, b, p) => a + (b - a) * p;

// Damped spring, stiffness 100, damping 14, mass 1 (about 5% overshoot, settles in ~0.5 s).
export function spring(dt) {
  if (dt <= 0) return 0;
  const w = 10, z = 0.7, wd = w * Math.sqrt(1 - z * z);
  return 1 - Math.exp(-z * w * dt) * (Math.cos(wd * dt) + ((z * w) / wd) * Math.sin(wd * dt));
}

// Entrance (spring) plus optional exit (ease-in, 60% of entrance).
export function anim(t, a, o = {}) {
  const dist = o.dist == null ? 40 : o.dist;
  const p = spring(t - a);
  let op = easeOut(lin(t, a, 0.25));
  let dy = (1 - p) * dist;
  let sc = (o.scaleFrom == null ? 0.96 : o.scaleFrom) + (1 - (o.scaleFrom == null ? 0.96 : o.scaleFrom)) * p;
  if (o.exit != null) {
    const e = easeIn(lin(t, o.exit, o.exitDur || 0.3));
    op *= 1 - e; dy -= (o.exitDist == null ? 30 : o.exitDist) * e; sc *= 1 - 0.03 * e;
  }
  return `opacity:${op.toFixed(3)};transform:translateY(${dy.toFixed(2)}px) scale(${sc.toFixed(4)});`;
}
export const rise = (t, a, dist = 24) => anim(t, a, { dist });

// Press: 1 -> 0.96 -> 1 over 8 frames at 60 fps.
export function press(t, at) {
  if (at == null || t < at) return 1;
  const dt = t - at, half = 4 / 60;
  if (dt < half) return 1 - 0.04 * easeOut(dt / half);
  if (dt < 2 * half) return 0.96 + 0.04 * easeInOut((dt - half) / half);
  return 1;
}

// Camera: one container per scene, ease-in-out micro push. Origin is the canvas centre unless given.
export function camera(t, a, b, o = {}) {
  const p = easeInOut(lin(t, a, b - a));
  // plus a tiny constant push so the frame never fully stops after the eased move
  const s = mix(o.from || 1, o.to || 1.04, p) + 0.004 * Math.max(0, t - a);
  const ox = o.ox == null ? 540 : o.ox, oy = o.oy == null ? 960 : o.oy;
  return `position:absolute;left:0;top:0;width:1080px;height:1920px;transform-origin:${ox}px ${oy}px;transform:scale(${s.toFixed(5)});`;
}

// Slow idle drift so nothing fully stops.
export const drift = (t, amp = 4, speed = 0.7, seed = 0) => `translate(${(amp * Math.sin(t * speed + seed)).toFixed(2)}px, ${(amp * Math.cos(t * speed * 0.8 + seed)).toFixed(2)}px)`;

// ---------- text ----------
// Kinetic caption. [brackets] = accent words, | = line break. Words 3 frames apart.
export function caption(text, t, start, o = {}) {
  const size = o.size || 78;
  const y = o.y == null ? 190 : o.y;
  if (t < start - 0.001) return '';
  if (o.end != null && t > o.end + 0.3) return '';
  let i = 0;
  const lines = text.split('|').map((line) => line.trim().split(/\s+/).map((w) => {
    const hl = /\[|\]/.test(w);
    const word = w.replace(/[\[\]]/g, '');
    const st = anim(t, start + (i++ * 3) / 60, { dist: size * 0.6, exit: o.end, exitDist: 24 });
    return `<span style="display:inline-block;margin-right:${(size * 0.24).toFixed(0)}px;${st}color:${hl ? (o.hl || C.accent) : (o.color || C.text)}">${word}</span>`;
  }).join('')).join('<br>');
  return `<div style="position:absolute;left:${o.x || 64}px;top:${y}px;width:${o.w || 950}px;font-size:${size}px;font-weight:800;letter-spacing:-0.035em;line-height:1.1;text-align:${o.align || 'left'}">${lines}</div>`;
}

// Small one-line note (disclaimers). text2 on bg is about 9:1 contrast.
export function note(text, t, start, o = {}) {
  if (t < start) return '';
  if (o.end != null && t > o.end + 0.3) return '';
  return `<div style="position:absolute;left:${o.x || 64}px;top:${o.y}px;width:${o.w || 950}px;font-size:${o.size || 34}px;font-weight:500;line-height:1.3;color:${o.color || C.text2};text-align:${o.align || 'left'};${anim(t, start, { dist: 16, exit: o.end })}">${text}</div>`;
}

// ---------- waveform ----------
export function rnd(i) { const x = Math.sin(i * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); }
const PROFILE = [14,22,34,26,44,58,40,30,52,74,62,42,30,56,90,70,50,36,60,84,66,46,32,54,72,56,38,26,44,62,48,32,22,14];
export function barHeights(t, n, maxH, energy = 1) {
  const hs = [];
  for (let i = 0; i < n; i++) {
    const base = PROFILE[Math.floor((i / n) * PROFILE.length)] / 90;
    const w = 5 + rnd(i) * 5, ph = rnd(i + 50) * 6.28;
    const m = 0.38 + 0.62 * Math.abs(Math.sin(t * w + ph)) * (0.7 + 0.3 * Math.sin(t * 2.1 + i * 0.3));
    hs.push(Math.max(maxH * 0.08, maxH * base * mix(0.25, m, energy)));
  }
  return hs;
}
export function waveform(t, o) {
  const n = o.n || 40, bw = o.bw || 14, gap = o.gap || 10, maxH = o.h || 400;
  const hs = barHeights(t, n, maxH, o.energy == null ? 1 : o.energy);
  const total = n * bw + (n - 1) * gap;
  const x0 = o.cx - total / 2;
  return hs.map((h, i) => {
    const appear = o.start == null ? 1 : spring(t - o.start - i * (1 / 60));
    const hh = h * clamp(appear, 0, 1.1);
    return `<div style="position:absolute;left:${(x0 + i * (bw + gap)).toFixed(1)}px;top:${(o.cy - hh / 2).toFixed(1)}px;width:${bw}px;height:${hh.toFixed(1)}px;border-radius:${bw / 2}px;background:${o.color || C.accent};opacity:${o.op == null ? 1 : o.op}"></div>`;
  }).join('');
}

// ---------- icons (paths from docs/design) ----------
export const I = {
  lock: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2.2" stroke-linecap="round"><rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/></svg>`,
  mic: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2.2" stroke-linecap="round"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg>`,
  back: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M15 5l-7 7 7 7"/></svg>`,
  edit: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 20h4L19 9l-4-4L4 16zM13 7l4 4"/></svg>`,
  search: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/></svg>`,
  share: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v13M7 8l5-5 5 5M5 14v5a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-5"/></svg>`,
  sparkle: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="${c}"><path d="M12 2l2.2 6.3L20 10l-5.8 1.7L12 18l-2.2-6.3L4 10l5.8-1.7z"/></svg>`,
  imp: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 15V3M7 10l5 5 5-5M5 21h14"/></svg>`,
  sliders: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="1.8" stroke-linecap="round"><path d="M4 7h10M18 7h2M4 17h4M12 17h8"/><circle cx="16" cy="7" r="2"/><circle cx="10" cy="17" r="2"/></svg>`,
  pause: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="${c}"><rect x="6" y="5" width="4" height="14" rx="1.5"/><rect x="14" y="5" width="4" height="14" rx="1.5"/></svg>`,
  bookmark: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M6 3h12v18l-6-4-6 4z"/></svg>`,
  rew: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12a8 8 0 1 0 2.4-5.7M4 4v4h4"/></svg>`,
  fwd: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 12a8 8 0 1 1-2.4-5.7M20 4v4h-4"/></svg>`,
  x: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="3" stroke-linecap="round"><path d="M6 6l12 12M18 6L6 18"/></svg>`,
  rewind2: (s, c) => `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="${c}"><path d="M11 6v12L2 12zM22 6v12l-9-6z"/></svg>`,
};
// Self-drawing check, p from 0 to 1.
export function check(s, c, p, sw = 3.6) {
  const len = 22;
  return `<svg width="${s}" height="${s}" viewBox="0 0 24 24" fill="none" stroke="${c}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12l5 5L20 7" stroke-dasharray="${len}" stroke-dashoffset="${(len * (1 - clamp(p))).toFixed(2)}"/></svg>`;
}
// App icon drawn as vector (geometry of store/icon-1024.png: five rounded bars, "Waveform M").
export function appIcon(size) {
  const bars = [[266, 238, 786], [389, 320, 672], [512, 422, 601], [635, 320, 672], [758, 238, 786]];
  return `<svg width="${size}" height="${size}" viewBox="0 0 1024 1024"><rect width="1024" height="1024" rx="230" fill="${C.iconBg}"/>${bars.map(([x, y1, y2]) => `<rect x="${x - 38}" y="${y1}" width="76" height="${y2 - y1}" rx="38" fill="${C.accent}"/>`).join('')}<rect x="4" y="4" width="1016" height="1016" rx="226" fill="none" stroke="${C.border}" stroke-width="8"/></svg>`;
}

// ---------- phone ----------
export const PHONE = { scale: 1.2, bezel: 12 };
export function phoneRect(o = {}) {
  const s = o.scale || PHONE.scale, bz = PHONE.bezel;
  const w = 390 * s + 2 * bz, h = 844 * s + 2 * bz;
  const x = o.cx == null ? 540 - w / 2 : o.cx - w / 2;
  const y = o.y == null ? 470 : o.y;
  return { x, y, w, h, s, bz };
}
// Convert a point in app (390x844) space to canvas space.
export function appToCanvas(px, py, o = {}) {
  const r = phoneRect(o);
  return [r.x + r.bz + px * r.s, r.y + r.bz + py * r.s];
}
export function phone(inner, o = {}) {
  const { x, y, w, h, s, bz } = phoneRect(o);
  return `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:${56 * s + bz}px;background:${C.surface};border:2px solid ${C.border};box-sizing:border-box;padding:${bz - 2}px;${o.style || ''}">
    <div style="position:relative;width:${390 * s}px;height:${844 * s}px;border-radius:${48 * s}px;overflow:hidden;background:${C.bg}">
      <div style="position:absolute;left:0;top:0;width:390px;height:844px;transform:scale(${s});transform-origin:0 0;color:${C.text}">
        ${inner}
        <div style="position:absolute;left:30px;top:17px;font-size:15px;font-weight:600">9:41</div>
        <div style="position:absolute;left:134px;top:11px;width:122px;height:34px;border-radius:17px;background:#000"></div>
      </div>
    </div>
  </div>`;
}

// ---------- touch cursor ----------
// moves: [{a, d, from:[x,y], to:[x,y]}], taps: [time]. Quadratic bezier arc, control offset 15%.
export function cursor(t, moves, taps = [], o = {}) {
  if (!moves.length) return '';
  const first = moves[0].a, last = moves[moves.length - 1];
  const hideAt = o.hideAt == null ? last.a + last.d + 0.6 : o.hideAt;
  if (t < first - 0.05 || t > hideAt + 0.2) return '';
  let pos = moves[0].from;
  for (const m of moves) {
    if (t < m.a) break;
    const p = cursorEase(lin(t, m.a, m.d));
    const [x0, y0] = m.from, [x1, y1] = m.to;
    const dx = x1 - x0, dy = y1 - y0, dist = Math.hypot(dx, dy) || 1;
    const cx = (x0 + x1) / 2 - (dy / dist) * dist * 0.15, cy = (y0 + y1) / 2 + (dx / dist) * dist * 0.15;
    const u = p;
    pos = [(1 - u) * (1 - u) * x0 + 2 * (1 - u) * u * cx + u * u * x1, (1 - u) * (1 - u) * y0 + 2 * (1 - u) * u * cy + u * u * y1];
  }
  const op = easeOut(lin(t, first - 0.05, 0.2)) * (1 - easeIn(lin(t, hideAt, 0.2)));
  let sc = 1, ring = '';
  for (const tp of taps) {
    if (t >= tp && t < tp + 0.25) sc = 1 - 0.18 * Math.sin(Math.PI * clamp((t - tp) / 0.14));
    if (t >= tp && t < tp + 0.45) {
      const q = easeOut(lin(t, tp, 0.45));
      ring = `<div style="position:absolute;left:${pos[0] - 34}px;top:${pos[1] - 34}px;width:68px;height:68px;border-radius:34px;border:4px solid ${C.text};box-sizing:border-box;opacity:${(0.8 * (1 - q)).toFixed(3)};transform:scale(${(1 + 0.9 * q).toFixed(3)})"></div>`;
    }
  }
  return `${ring}<div style="position:absolute;left:${(pos[0] - 30).toFixed(1)}px;top:${(pos[1] - 30).toFixed(1)}px;width:60px;height:60px;border-radius:30px;background:${C.text};border:4px solid ${C.bg};box-sizing:border-box;opacity:${(0.88 * op).toFixed(3)};transform:scale(${sc.toFixed(3)})"></div>`;
}

// ---------- counter ----------
// Counts from a to b over ~1 s (ease-out) starting at `start`.
export function countUp(t, start, from, to, dur = 1) {
  return mix(from, to, easeOut(lin(t, start, dur)));
}

// ---------- end card ----------
export function endCard(t, a, o = {}) {
  if (t < a) return '';
  const k = (i) => a + 0.05 + (i * 4) / 60;
  return `<div style="position:absolute;inset:0;background:${C.bg};opacity:${easeOut(lin(t, a, 0.2)).toFixed(3)}">
    <div style="${camera(t, a, a + 4, { to: 1.03 })}">
      <div style="position:absolute;left:0;right:0;top:420px;display:flex;flex-direction:column;align-items:center;transform:${drift(t, 3, 0.6)}">
        <div style="${anim(t, k(0), { dist: 60, scaleFrom: 0.8 })}">${appIcon(280)}</div>
        <div style="margin-top:46px;font-size:150px;font-weight:800;letter-spacing:-0.045em;line-height:1;${anim(t, k(1), { dist: 50 })}">${END_CARD.name}</div>
        <div style="margin-top:30px;font-size:46px;font-weight:600;color:${C.text2};${anim(t, k(2), { dist: 30 })}">${END_CARD.store}</div>
        <div style="margin-top:56px;height:112px;padding:0 64px;border-radius:56px;background:${C.accent};color:${C.onAccent};font-size:56px;font-weight:800;display:flex;align-items:center;letter-spacing:-0.02em;${anim(t, k(3), { dist: 40, scaleFrom: 0.85 })}">${END_CARD.cta}</div>
        <div style="margin-top:52px;display:flex;align-items:center;gap:16px;font-size:38px;font-weight:600;color:${C.text};${anim(t, k(4), { dist: 30 })}">${I.lock(38, C.accent)}${END_CARD.privacy}</div>
      </div>
    </div>
    ${o.extra || ''}
  </div>`;
}

// Hook scene shared by every reel: kinetic headline over a live waveform.
export function hookScene(t, text, end = 1.78) {
  return `<div style="${camera(t, 0, end + 0.22, { to: 1.03 })}">
      ${waveform(t, { cx: 540, cy: 1230, n: 36, bw: 14, gap: 12, h: 440, start: 0.1, op: 1 })}
    </div>
    ${caption(text, t, 0.02, { y: 300, size: 112, end })}`;
}
