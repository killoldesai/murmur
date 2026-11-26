// Scene renderers. Each takes global time t (s) and the hook variant, and returns HTML.
// Layout follows storyboards.md; scene boundaries come from config.SCENES.
import { COLORS as C2, HOOKS, COPY, PRICES, R5_VO_SHIFT } from './config.js';
import {
  C, anim, rise, press, camera, drift, caption, note, waveform, barHeights, I, check, phone, phoneRect, appToCanvas,
  cursor, countUp, endCard, hookScene, spring, lin, easeOut, easeIn, easeInOut, mix, clamp, prog,
} from './lib.js';
import { libraryScreen, recordingScreen, noteScreen, summaryScreen, dictionaryScreen } from './screens.js';

const bgFill = `<div style="position:absolute;inset:0;background:${C.bg}"></div>`;
const wrap = (inner) => `${bgFill}${inner}`;

// ---------------- R1 privacy ----------------
const R1 = COPY.r1;
const SERVERS = [200, 540, 880];
const SERVER_Y = 520, SERVER_H = 230;
const LAND = [3.3, 4.4, 5.5];
const PHONE_START = [540, 1240];

function chipHTML(x, y, s, op = 1) {
  const bars = [10, 22, 34, 18, 40, 26, 14, 30, 12].map((h, i) => `<span style="width:7px;height:${h}px;border-radius:4px;background:${C.onAccent}"></span>`).join('');
  return `<div style="position:absolute;left:${(x - 100).toFixed(1)}px;top:${(y - 42).toFixed(1)}px;width:200px;height:84px;border-radius:42px;background:${C.accent};display:flex;align-items:center;justify-content:center;gap:6px;opacity:${op.toFixed(3)};transform:scale(${s.toFixed(3)})">${bars}</div>`;
}
// Chip position for "upload time" tau (seconds on the forward timeline).
function chipPos(tau) {
  const pts = [[PHONE_START[0], PHONE_START[1]], ...SERVERS.map((x) => [x, SERVER_Y + 150])];
  const starts = [2.7, 3.8, 4.9];
  let pos = pts[0];
  for (let i = 0; i < 3; i++) {
    if (tau < starts[i]) break;
    const p = easeInOut(lin(tau, starts[i], 0.6));
    const [x0, y0] = pts[i], [x1, y1] = pts[i + 1];
    const cx = (x0 + x1) / 2, cy = Math.min(y0, y1) - 220;
    pos = [(1 - p) ** 2 * x0 + 2 * (1 - p) * p * cx + p * p * x1, (1 - p) ** 2 * y0 + 2 * (1 - p) * p * cy + p * p * y1];
  }
  return pos;
}
function serverBox(t, i, copies, enterAt, exitAt) {
  const x = SERVERS[i] - 130;
  const has = copies > i;
  const landAge = has ? t - 0 : 0;
  const slots = [0, 1, 2].map((k) => {
    const filled = has && k === 1;
    return `<div style="height:22px;border-radius:11px;background:${filled ? C.record : C.raised};display:flex;align-items:center;padding:0 10px;gap:6px">${filled ? '' : `<span style="width:8px;height:8px;border-radius:4px;background:${C.text3}"></span>`}</div>`;
  }).join('');
  return `<div style="position:absolute;left:${x}px;top:${SERVER_Y}px;width:260px;height:${SERVER_H}px;border-radius:28px;background:${C.surface};border:2px solid ${has ? C.record : C.border};box-sizing:border-box;padding:22px;display:flex;flex-direction:column;gap:14px;${anim(t, enterAt, { dist: 60, exit: exitAt })}">
    <div style="font-size:30px;font-weight:700;color:${C.text2}">${R1.server}</div>${slots}</div>`;
}
function phoneGlyph(x, y, w, h, inner) {
  return `<div style="position:absolute;left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:${w * 0.16}px;background:${C.surface};border:4px solid ${C.border};box-sizing:border-box;padding:14px">
    <div style="position:relative;width:100%;height:100%;border-radius:${w * 0.12}px;background:${C.bg};overflow:hidden">${inner}
      <div style="position:absolute;left:50%;top:12px;width:${w * 0.3}px;margin-left:-${w * 0.15}px;height:${w * 0.07}px;border-radius:${w * 0.035}px;background:#000"></div></div></div>`;
}
function counterHTML(t, value, enterAt, exitAt, color) {
  return `<div style="position:absolute;left:0;width:1080px;top:800px;display:flex;justify-content:center;align-items:baseline;gap:24px;${anim(t, enterAt, { dist: 30, exit: exitAt })}">
    <span style="font-size:40px;font-weight:600;color:${C.text2}">${R1.counter}</span>
    <span style="font-size:110px;font-weight:800;color:${color};font-variant-numeric:tabular-nums;letter-spacing:-0.03em">${value}</span></div>`;
}

function r1Upload(t, v, S) {
  let copies = 0;
  LAND.forEach((l) => { if (t >= l) copies++; });
  // counter eases over ~1 s per landing
  const val = LAND.reduce((acc, l) => acc + clamp(easeOut(lin(t, l, 1))), 0);
  const shown = Math.round(val);
  const [cx, cy] = chipPos(t);
  const flying = t >= 2.6 && t < 5.6;
  const chipScale = t < 2.6 ? spring(t - 2.4) : t < 5.5 ? 0.9 : 0.9 * (1 - easeIn(lin(t, 5.5, 0.2)));
  const glyphWave = waveform(t, { cx: 540, cy: 1240, n: 12, bw: 10, gap: 8, h: 150 });
  return wrap(`<div style="${camera(t, 2, S.end, { to: 1.04 })}">
      ${SERVERS.map((_, i) => serverBox(t, i, copies, 2.2 + (i * 4) / 60)).join('')}
      ${counterHTML(t, shown, 2.5, null, shown ? C.record : C.text)}
      <div style="${anim(t, 2.1, { dist: 80 })}">${phoneGlyph(400, 1000, 280, 480, '')}</div>
      <div style="${anim(t, 2.25, { dist: 80 })}">${t < 2.7 ? glyphWave : ''}</div>
      ${t >= 2.4 && t < 5.7 ? chipHTML(cx, cy, Math.max(0, chipScale)) : ''}
    </div>
    ${caption(R1.upload, t, S.L('upload', 2.05), { end: S.L('copies', 5.0) - 0.25 })}
    ${caption(R1.copies, t, S.L('copies', 5.0), { end: S.end - 0.28 })}`);
}

function r1Rewind(t, v, S) {
  // Reverse the upload timeline from tau 5.6 to 2.6 over 8.0-9.2 s.
  const rp = easeInOut(lin(t, 8.0, 1.2));
  const tau = mix(5.6, 2.6, rp);
  let copies = 0;
  LAND.forEach((l) => { if (tau >= l) copies++; });
  const val = Math.round(countUp(t, 8.05, 3, 0, 1.1));
  const [cx, cy] = chipPos(tau);
  const back = t < 9.3;
  // Phone glyph grows from the small one to a big centred one.
  const g = easeInOut(lin(t, 9.3, 0.8));
  const gw = mix(280, 440, g), gh = mix(480, 760, g), gx = 540 - gw / 2, gy = mix(1000, 580, g);
  const wavesOp = 1 - easeIn(lin(t, 9.7, 0.3));
  const lines = R1.lines.map((txt, i) => {
    const at = 10.05 + (i * 4) / 60;
    return `<div style="background:${C.surface};border:1px solid ${C.border};border-radius:20px;padding:14px 16px;display:flex;flex-direction:column;gap:6px;${anim(t, at, { dist: 30 })}">
      <span style="font-size:20px;color:${C.text2};font-variant-numeric:tabular-nums">00:${String(2 + i * 5).padStart(2, '0')}</span>
      <span style="font-size:27px;line-height:1.3;color:${C.text};font-weight:500">${txt}</span></div>`;
  }).join('');
  const inner = t < 9.3 ? '' : `<div style="position:absolute;left:18px;right:18px;top:${gh * 0.12}px;display:flex;flex-direction:column;gap:14px">${t >= 10.05 ? lines : ''}</div>
     ${t < 10.3 ? `<div style="position:absolute;inset:0;opacity:${wavesOp}">${waveform(t, { cx: gw / 2 - 18, cy: gh / 2 - 18, n: 14, bw: 10, gap: 8, h: 180 * mix(1, 0.2, easeIn(lin(t, 9.8, 0.4))) })}</div>` : ''}`;
  const staysAt = 10.4;
  return wrap(`<div style="${camera(t, 8, S.end, { to: 1.05, oy: 1000 })}">
      ${SERVERS.map((_, i) => serverBox(t, i, copies, -1, 9.2 + (i * 3) / 60)).join('')}
      ${counterHTML(t, val, -1, 9.25, val ? C.record : C.text)}
      ${back ? chipHTML(cx, cy, 0.9) : ''}
      ${phoneGlyph(gx, gy, gw, gh, inner)}
      ${t < 9.3 ? `<div style="position:absolute;left:0;top:0">${''}</div>` : ''}
      <div style="position:absolute;left:0;width:1080px;top:1370px;display:flex;justify-content:center;${anim(t, staysAt, { dist: 24 })}">
        <span style="display:flex;align-items:center;gap:12px;height:68px;padding:0 28px;border-radius:34px;background:${C.selected};border:2px solid ${C.accent};font-size:32px;font-weight:600;color:${C.text};box-sizing:border-box">${I.lock(30, C.accent)}${R1.stays}</span></div>
    </div>
    ${t < 9.4 ? `<div style="position:absolute;left:64px;top:190px;display:flex;align-items:center;gap:16px;height:84px;padding:0 30px;border-radius:42px;background:${C.surface};border:2px solid ${C.border};box-sizing:border-box;font-size:40px;font-weight:700;${anim(t, 8.0, { dist: 20, exit: 9.1 })}">${I.rewind2(36, C.text)}${R1.rewind}</div>` : ''}
    ${caption(R1.local, t, S.L('local', 9.4), { size: 76 })}
    ${note(R1.localNote, t, S.L('icloud', 10.8), { y: S.voiced ? 1490 : 1460, size: 32, align: 'center' })}`);
}

function r1Record(t, v, S) {
  const btn = appToCanvas(195, 776);
  const tap = 15.0;
  const screen = t < 15.25 ? libraryScreen(t, { start: 14.0, pressAt: tap }) : recordingScreen(t, { start: 15.25, t0: 15.25 });
  return wrap(`<div style="${camera(t, 14, S.end, { to: 1.04 })}">
      <div style="${anim(t, 14.0, { dist: 80 })}">${phone(screen)}</div>
      ${cursor(t, [{ a: 14.35, d: 0.6, from: [900, 1420], to: btn }], [tap], { hideAt: 15.35 })}
    </div>
    ${caption(R1.record, t, S.L('record', 14.05), { end: S.end - 0.25 })}`);
}

// ---------------- R2 price ----------------
const R2 = COPY.r2;
function r2Ticker(t, v, S) {
  const tiles = Array.from({ length: 24 }, (_, i) => {
    const col = i % 6, row = Math.floor(i / 6);
    const x = 125 + col * 142, y = 520 + row * 142;
    const at = 2.3 + i * 0.05;
    const on = t >= at;
    const s = on ? 0.9 + 0.1 * spring(t - at) : 1;
    return `<div style="position:absolute;left:${x}px;top:${y}px;width:120px;height:120px;border-radius:26px;background:${on ? C.record : C.surface};border:2px solid ${on ? C.record : C.border};box-sizing:border-box;display:flex;align-items:center;justify-content:center;font-size:32px;font-weight:700;color:${on ? '#2A0B18' : C.text3};transform:scale(${s.toFixed(3)});${anim(t, 2.05 + (row * 6 + col) * (1 / 60), { dist: 30 })}">${i + 1}</div>`;
  }).join('');
  const m = Math.round(countUp(t, 2.3, 0, 24, 1.2));
  const total = (m * PRICES.monthlyValue).toFixed(2);
  return wrap(`<div style="${camera(t, 2, S.end, { to: 1.04 })}">
      ${tiles}
      <div style="position:absolute;left:125px;width:830px;top:1130px;display:flex;justify-content:space-between;${anim(t, 2.2, { dist: 40 })}">
        <div style="display:flex;flex-direction:column;gap:6px"><span style="font-size:36px;font-weight:600;color:${C.text2}">${R2.months}</span><span style="font-size:120px;font-weight:800;letter-spacing:-0.03em;font-variant-numeric:tabular-nums">${m}</span></div>
        <div style="display:flex;flex-direction:column;gap:6px;align-items:flex-end"><span style="font-size:36px;font-weight:600;color:${C.text2}">${R2.total}</span><span style="font-size:120px;font-weight:800;letter-spacing:-0.03em;color:${C.record};font-variant-numeric:tabular-nums">$${total}</span></div>
      </div>
    </div>
    ${caption(R2.ticker, t, S.L('ticker', 2.05), { size: 76, end: S.end - 0.28 })}`);
}
function planCards(t, o) {
  return R2.cards.map((c, i) => {
    const y = 470 + i * 236;
    const sel = o.sel != null && c.id === o.sel && t >= o.selAt;
    const dim = o.sel != null && c.id !== o.sel ? easeOut(lin(t, o.selAt, 0.4)) : 0;
    const selP = sel ? easeOut(lin(t, o.selAt, 0.3)) : 0;
    const sc = c.id === o.sel ? press(t, o.pressAt) : 1;
    const entry = o.enter == null ? '' : anim(t, o.enter + (i * 4) / 60, { dist: 140 });
    return `<div style="position:absolute;left:64px;top:${y}px;width:952px;height:212px;${entry}">
      <div style="width:100%;height:100%;border-radius:32px;background:${sel ? C.selected : C.surface};border:${sel ? 4 : 2}px solid ${sel ? C.accent : C.border};box-sizing:border-box;padding:0 40px;display:flex;align-items:center;justify-content:space-between;opacity:${(1 - 0.6 * dim).toFixed(3)};transform:scale(${(sc * (1 + 0.02 * selP)).toFixed(4)})">
        <div style="display:flex;flex-direction:column;gap:10px">
          ${c.badge ? `<span style="align-self:flex-start;height:40px;padding:0 16px;border-radius:20px;background:${sel ? C.accent : C.selected};color:${sel ? C.onAccent : C.accent};font-size:22px;font-weight:800;letter-spacing:0.08em;display:flex;align-items:center">${c.badge}</span>` : ''}
          <span style="font-size:54px;font-weight:800;letter-spacing:-0.02em">${c.name}</span>
          <span style="font-size:32px;color:${C.text2}">${c.sub}</span>
        </div>
        <div style="display:flex;flex-direction:column;align-items:flex-end;gap:4px">
          <span style="font-size:80px;font-weight:800;letter-spacing:-0.03em">${c.price}</span>
          <span style="font-size:32px;color:${C.text2}">${c.per}</span>
        </div>
      </div></div>`;
  }).join('');
}
function r2Plans(t, v, S) {
  return wrap(`<div style="${camera(t, 5.5, S.end, { to: 1.03, oy: 800 })}">${planCards(t, { enter: 5.6 })}</div>
    ${caption(R2.plans, t, S.L('plans', 5.55), { end: S.end - 0.28 })}
    ${S.voiced ? '' : note(R2.freeNote, t, 6.3, { y: 1210, end: S.end - 0.28 })}
    ${note(R2.localPrice, t, 6.4, { y: 1330, color: C.text3, size: 30, end: S.end - 0.28 })}`);
}
function r2Lifetime(t, v, S) {
  const target = [540, 470 + 236 + 106];
  return wrap(`<div style="${camera(t, 11, S.end, { to: 1.04, oy: target[1] })}">
      ${planCards(t, { sel: 'lifetime', selAt: 11.88, pressAt: 11.85 })}
      ${cursor(t, [{ a: 11.15, d: 0.65, from: [920, 1400], to: [760, target[1] + 20] }], [11.85], { hideAt: 12.4 })}
    </div>
    ${caption(R2.once, t, S.L('once', 11.05))}
    ${S.voiced ? note(R2.freeNote, t, S.L('free', 11.3), { y: 1210 }) : ''}
    ${note(R2.localPrice, t, 11.3, { y: 1330, color: C.text3, size: 30 })}`);
}

// ---------------- R4 summary ----------------
const R4 = COPY.r4;
const R4PH = { scale: 1.15, y: 490 };
const R4COLORS = [C.accent, C2.orange, C2.lilac, C2.pink];
function tangleSVG(t, amp, op, rowYs) {
  const paths = R4COLORS.map((col, k) => {
    let d = '';
    for (let x = 90; x <= 990; x += 10) {
      const u = (x - 90) / 900;
      const baseY = rowYs ? rowYs[k] : 980 + (k - 1.5) * 40;
      const y = baseY + amp * (Math.sin(u * (6 + k * 2.3) + t * (2.2 + k * 0.6) + k) * 0.6 + Math.sin(u * (13 - k) - t * (1.7 + k * 0.4)) * 0.4) * Math.sin(Math.PI * u);
      d += `${x === 90 ? 'M' : 'L'}${x},${y.toFixed(1)} `;
    }
    return `<path d="${d}" fill="none" stroke="${col}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>`;
  }).join('');
  return `<svg width="1080" height="1920" style="position:absolute;left:0;top:0;opacity:${op.toFixed(3)}">${paths}</svg>`;
}
function r4Tangle(t, v, S) {
  const amp = 260 * clamp(spring(t - 2.05), 0, 1.1);
  return wrap(`<div style="${camera(t, 2, S.end, { to: 1.04 })}">${tangleSVG(t, amp, 1)}</div>
    ${caption(R4.before, t, S.L('before', 2.05), { size: 76, end: S.end - 0.28 })}`);
}
const r4segs = () => R4.segs.map(([time, text]) => ({ i: 'S', who: R4.who, color: C.accent, time, text }));
function r4Note(t, start, extra = {}) {
  const cur = t < 5.8 ? 0 : clamp(Math.floor((t - 5.8) / 1.3) + 1, 0, 3);
  const pr = [4, 17, 32, 68][cur];
  const secs = [0, 41, 78, 167][cur];
  const curTime = `${Math.floor(secs / 60)}:${String(secs % 60).padStart(2, '0')} / 4:02`;
  return noteScreen(t, { start, rowStart: start + 0.2, rowStagger: 4 / 60, title: R4.title, meta: R4.meta, segs: r4segs(), cur, progress: pr, curTime, ...extra });
}
function r4Transcript(t, v, S) {
  const flat = easeInOut(lin(t, 4.0, 0.5));
  const rowYs = [0, 1, 2, 3].map((k) => appToCanvas(0, 270 + k * 100, R4PH)[1]);
  const ys = [0, 1, 2, 3].map((k) => mix(980 + (k - 1.5) * 40, rowYs[k], flat));
  return wrap(`<div style="${camera(t, 4, S.end, { to: 1.04 })}">
      <div style="${anim(t, 4.25, { dist: 60 })}">${phone(r4Note(t, 4.3), R4PH)}</div>
      ${t < 4.75 ? tangleSVG(t, 260 * (1 - flat), 1 - easeIn(lin(t, 4.4, 0.3)), ys) : ''}
    </div>
    ${caption(R4.after, t, S.L('after', 4.6), { size: 72, end: S.end - 0.28 })}`);
}
function r4Summary(t, v, S) {
  const tab = appToCanvas(292, 190, R4PH);
  const tap = 10.95;
  const items = R4.items.map(([text, meta], i) => ({ text, meta, at: 12.4 + i }));
  const screen = t < 11.1
    ? r4Note(t, -10, { tabPressAt: tap })
    : summaryScreen(t, { start: 11.1, title: R4.title, meta: R4.meta, summary: R4.summaryText, items });
  return wrap(`<div style="${camera(t, 10, S.end, { to: 1.04 })}">
      ${phone(screen, R4PH)}
      ${cursor(t, [{ a: 10.25, d: 0.6, from: [930, 1380], to: tab }], [tap], { hideAt: 11.3 })}
    </div>
    ${caption(R4.summary, t, S.L('summary', 10.05), { size: 72, end: S.end - 0.3 })}
    ${note(`${R4.aiNote} ${R4.proNote}`, t, S.L('ai', 10.6), { y: 372, size: 30, end: S.end - 0.3 })}`);
}

// ---------------- R5 dictionary ----------------
const R5 = COPY.r5;
const mis = (w) => `<span style="color:#FF8FA3;background:#3A1C22;border-bottom:2px solid ${C.record};padding:0 3px;border-radius:4px">${w}</span>`;
const ok = (w) => `<span style="color:#9FF7E4;background:${C.selected};border-bottom:2px solid ${C.accent};padding:0 3px;border-radius:4px">${w}</span>`;
function r5Wrong(t, v, S) {
  const segs = [
    { i: 'S', who: 'Sam', color: C.accent, time: '00:04', text: 'Quick one before standup.' },
    { i: 'P', who: 'Priya', color: C2.orange, time: '00:09', text: `Did ${mis(R5.misspelled)} see the new timeline?` },
    { i: 'S', who: 'Sam', color: C.accent, time: '00:15', text: `Not yet. I’ll send it to ${mis(R5.misspelled)} tonight.` },
    { i: 'P', who: 'Priya', color: C2.orange, time: '00:22', text: 'Great. She wants the deck by Friday.' },
  ];
  return wrap(`<div style="${camera(t, 2.6, 3.8, { to: 1.22, oy: 860 })}">
      <div style="${anim(t, 2.0, { dist: 80 })}">${phone(noteScreen(t, { start: 2.05, rowStagger: 4 / 60, title: R5.title, meta: R5.meta, segs, cur: -1, progress: 4, curTime: '0:22 / 12:40' }))}</div>
    </div>
    ${caption(R5.wrong, t, S.L('wrong', 2.1), { end: S.end - 0.28 })}`);
}
const BASE_WORDS = [['Priya', 'n'], ['Jordan', 'n'], ['CloudKit', 't'], ['Q4 OKRs', 't'], ['Dr. Okafor', 'n'], ['glycolysis', 't']];
function r5Dictionary(t, v, S) {
  const n = t < 5.9 ? 0 : clamp(Math.floor((t - 5.9) / 0.16) + 1, 0, R5.word.length);
  const tap = 7.5;
  const typed = t < tap + 0.08 ? R5.word.slice(0, n) : '';
  const words = t >= 7.6 ? [[R5.word, 'n', 7.6], ...BASE_WORDS] : BASE_WORDS;
  const add = appToCanvas(337, 250);
  return wrap(`<div style="${camera(t, 5, S.end, { to: 1.04, oy: 760 })}">
      <div style="${anim(t, 5.0, { dist: 80 })}">${phone(dictionaryScreen(t, { start: 5.05, typed, focused: true, words, addPressAt: tap }))}</div>
      ${cursor(t, [{ a: 6.8, d: 0.6, from: [920, 1400], to: add }], [tap], { hideAt: 7.9 })}
    </div>
    ${caption(R5.add, t, S.L('add', 5.1), { end: S.end - 0.3 })}`);
}
function r5Next(t, v, S) {
  // Voiced cut: the corrected note lands before the word "knows" (see R5_VO_SHIFT).
  const k = S.voiced ? R5_VO_SHIFT : 0;
  const swap = 12.2 - k;
  const segs = [
    { i: 'S', who: 'Sam', color: C.accent, time: '00:01', text: `Sent the deck to ${ok(R5.word)}. She’ll review it Friday.` },
    { i: 'S', who: 'Sam', color: C.accent, time: '00:06', text: 'Then we lock the scope next week.' },
  ];
  const screen = t < swap
    ? recordingScreen(t, { start: 10.55, t0: 10.55 })
    : noteScreen(t, { start: swap, rowStagger: 4 / 60, title: R5.newTitle, meta: R5.newMeta, segs, cur: 0, progress: 18, curTime: '0:01 / 0:09' });
  const by = appToCanvas(0, 262)[1];
  const bx = phoneRect().x + phoneRect().w + 70;
  const ck = 13.0 - k;
  const cp = spring(t - ck);
  const badge = t >= ck ? `<div style="position:absolute;left:${bx - 60}px;top:${by - 60}px;width:120px;height:120px;border-radius:60px;background:${C.accent};display:flex;align-items:center;justify-content:center;transform:scale(${clamp(cp, 0, 1.2).toFixed(3)})">${check(64, C.onAccent, easeOut(lin(t, ck + 0.08, 0.35)), 3.4)}</div>` : '';
  return wrap(`<div style="${t < swap ? camera(t, 10.5, swap, { to: 1.03 }) : camera(t, 12.4 - k, 13.4 - k, { to: 1.08, oy: by })}">
      <div style="${anim(t, 10.5, { dist: 80 })}">${phone(screen)}</div>
      ${badge}
    </div>
    ${caption(R5.next, t, S.L('next', 10.6), { end: S.end - 0.3 })}
    ${note(R5.note, t, S.L('guide', 11.0), { y: 390, size: 32, end: S.end - 0.3 })}`);
}

// ---------------- registry ----------------
const hook = (id) => (t, v, S) => wrap(hookScene(t, HOOKS[id][v], S.end - 0.22));
export const REELS = {
  r1: { hook: hook('r1'), upload: r1Upload, rewind: r1Rewind, record: r1Record, end: (t) => endCard(t, 17) },
  r2: { hook: hook('r2'), ticker: r2Ticker, plans: r2Plans, lifetime: r2Lifetime, end: (t) => endCard(t, 16) },
  r4: {
    hook: hook('r4'), tangle: r4Tangle, transcript: r4Transcript, summary: r4Summary,
    end: (t) => endCard(t, 16.5, { extra: `<div style="position:absolute;left:0;width:1080px;top:1400px;text-align:center;font-size:32px;font-weight:500;color:${C.text2}">${R4.aiNote}</div>` }),
  },
  r5: { hook: hook('r5'), wrong: r5Wrong, dictionary: r5Dictionary, next: r5Next, end: (t) => endCard(t, 16.5) },
};
