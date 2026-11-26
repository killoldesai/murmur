import { C, rise, press, prog, easeOut, barHeights, I, check } from './lib.js';
// App screens recreated from docs/design/iphone/*.dc.html, in the design's 390x844 point space.
// Each takes time t and options and returns HTML. Translucent design fills are replaced by
// their solid theme equivalents (flat style).

const card = (extra = '') => `background:${C.surface};border:1px solid ${C.border};${extra}`;
const circleBtn = (icon, s = 44) => `<div style="width:${s}px;height:${s}px;border-radius:${s / 2}px;${card()}box-sizing:border-box;display:flex;align-items:center;justify-content:center">${icon}</div>`;

function libraryScreen(t, o = {}) {
  const a = o.start || 0;
  const chips = ['All', 'Meetings', 'Lectures', 'Ideas'].map((l, i) => `<div style="height:36px;padding:0 16px;border-radius:18px;box-sizing:border-box;display:flex;align-items:center;font-size:14px;font-weight:600;${i === 0 ? `background:${C.accent};color:${C.onAccent};border:1px solid ${C.accent}` : card()}">${l}</div>`).join('');
  const row = (d, color, glyph, title, dur, body, meta) => `<div style="display:flex;gap:14px;border-radius:22px;padding:16px;${card()}${rise(t, a + d, 18)}">
      <div style="flex-shrink:0;width:46px;height:46px;border-radius:14px;background:${color};display:flex;align-items:center;justify-content:center;gap:3px">${glyph}</div>
      <div style="flex-grow:1;display:flex;flex-direction:column;gap:6px;min-width:0">
        <div style="display:flex;justify-content:space-between;gap:8px"><span style="font-size:16px;font-weight:600">${title}</span><span style="font-size:13px;color:${C.text2}">${dur}</span></div>
        <div style="font-size:14px;color:${C.text2};line-height:1.45">${body}</div>
        ${meta}
      </div></div>`;
  const mini = [14, 22, 10, 18].map((h, i) => `<span style="width:3px;height:${(h * (0.6 + 0.4 * Math.abs(Math.sin(t * 3 + i)))).toFixed(1)}px;border-radius:2px;background:${C.onAccent}"></span>`).join('');
  const sc = press(t, o.pressAt);
  const ring = 1 + 0.12 * ((t * 0.8) % 1);
  return `<div style="position:absolute;inset:0;padding:62px 20px 0;display:flex;flex-direction:column;gap:16px">
    <div style="display:flex;justify-content:space-between;align-items:flex-end;${rise(t, a, 18)}">
      <div style="display:flex;flex-direction:column;gap:4px"><span style="font-size:13px;color:${C.text2};font-weight:500">Good evening</span><span style="font-size:38px;font-weight:800;letter-spacing:-0.035em">Murmur</span></div>
      <div style="display:flex;gap:8px">${circleBtn(I.imp(20, C.text), 46)}${circleBtn(I.sliders(20, C.text), 46)}</div>
    </div>
    <div style="display:flex;align-items:center;gap:10px;border-radius:16px;padding:0 16px;height:50px;${card()}color:${C.text2};${rise(t, a + 0.08, 18)}">${I.search(18, C.text2)}<span style="font-size:15px">Search every word you’ve said</span></div>
    <div style="display:flex;gap:8px;${rise(t, a + 0.14, 18)}">${chips}</div>
    <div style="display:flex;flex-direction:column;gap:12px;padding-top:6px">
      <div style="font-size:12px;font-weight:700;color:${C.text2};letter-spacing:0.1em;text-transform:uppercase;${rise(t, a + 0.2, 18)}">Today</div>
      ${row(0.26, C.accent, mini, 'Product sync — Q4 roadmap', '42:10', 'We agreed to ship the Watch app first and move sync to December…', `<div style="display:flex;gap:8px;align-items:center"><span style="display:flex;align-items:center;gap:5px;height:24px;padding:0 9px;border-radius:12px;background:${C.selected};border:1px solid #2C5A51;font-size:12px;color:#9FF7E4;font-weight:600">${I.sparkle(11, '#9FF7E4')}Summary</span><span style="font-size:12px;color:${C.text2}">3 speakers · 10:30 AM</span></div>`)}
      ${row(0.34, '#FFB86B', `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#2A0B18" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3z"/></svg>`, 'Onboarding idea', '1:24', 'Show the airplane-mode demo first…', `<span style="font-size:12px;color:${C.text2}">From Apple Watch · 8:05 AM</span>`)}
      <div style="margin-top:8px;font-size:12px;font-weight:700;color:${C.text2};letter-spacing:0.1em;text-transform:uppercase;${rise(t, a + 0.4, 18)}">Yesterday</div>
      ${row(0.46, '#A9B4FF', `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#110A2E" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 8l9-4 9 4-9 4-9-4zM7 10v5c0 1.5 2.2 3 5 3s5-1.5 5-3v-5"/></svg>`, 'Biology 201 — Lecture 8', '1:12:04', 'Cellular respiration, starting with glycolysis…', '')}
    </div>
  </div>
  <div style="position:absolute;left:0;right:0;bottom:0;height:150px;background:${C.bg};border-top:1px solid #22222A;display:flex;flex-direction:column;align-items:center;justify-content:flex-end;gap:10px;padding-bottom:28px;box-sizing:border-box">
    <div style="position:relative;width:80px;height:80px">
      <div style="position:absolute;inset:0;border-radius:40px;border:2px solid ${C.accent};opacity:${(1 - ((t * 0.8) % 1)).toFixed(2)};transform:scale(${ring.toFixed(3)})"></div>
      <div style="position:absolute;inset:0;border-radius:40px;background:${C.accent};display:flex;align-items:center;justify-content:center;transform:scale(${sc.toFixed(4)})">${I.mic(32, C.onAccent)}</div>
    </div>
    <span style="display:flex;align-items:center;gap:6px;font-size:12px;color:${C.text2}">${I.lock(12, '#7FF2DA')}Stays on your iPhone</span>
  </div>`;
}

function recordingScreen(t, o = {}) {
  const a = o.start || 0;
  const secs = Math.max(0, Math.floor(t - (o.t0 == null ? a : o.t0)));
  const mm = String(Math.floor(secs / 60)).padStart(2, '0'), ss = String(secs % 60).padStart(2, '0');
  const hs = barHeights(t, 34, 92, 1);
  const bars = hs.map((h) => `<span style="width:4px;border-radius:2px;background:${C.accent};height:${h.toFixed(1)}px"></span>`).join('');
  const rot = (t * 120) % 360;
  const blink = 0.4 + 0.6 * Math.abs(Math.cos(t * 2.6));
  return `<div style="position:absolute;inset:0;box-sizing:border-box;display:flex;flex-direction:column;align-items:center;padding:62px 24px 46px">
    <div style="align-self:stretch;display:flex;justify-content:space-between;align-items:center;${rise(t, a, 18)}">
      <div style="height:40px;padding:0 16px;border-radius:20px;${card()}display:flex;align-items:center;font-size:15px;box-sizing:border-box">Cancel</div>
      <div style="display:flex;align-items:center;gap:6px;height:34px;padding:0 14px;border-radius:17px;${card()}box-sizing:border-box;font-size:13px;color:#D8D6E4">${I.lock(13, '#7FF2DA')}Private · Offline</div>
    </div>
    <div style="flex-grow:1;align-self:stretch;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:36px">
      <div style="position:relative;width:260px;height:260px;display:flex;align-items:center;justify-content:center;${rise(t, a + 0.08, 18)}">
        <div style="position:absolute;inset:14px;border-radius:116px;background:${C.panel};border:1px solid #22222A"></div>
        <div style="position:absolute;inset:0;border-radius:130px;border:3px solid #22222A;border-top-color:${C.accent};box-sizing:border-box;transform:rotate(${rot.toFixed(1)}deg)"></div>
        <div style="position:relative;width:200px;height:200px;border-radius:100px;${card()}box-sizing:border-box;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px">
          <div style="display:flex;align-items:center;gap:7px;font-size:13px;color:${C.record};font-weight:600;letter-spacing:0.04em;text-transform:uppercase"><span style="width:7px;height:7px;border-radius:4px;background:${C.record};opacity:${blink.toFixed(2)}"></span>Recording</div>
          <div style="font-size:52px;font-weight:200;letter-spacing:-0.03em;font-variant-numeric:tabular-nums">${mm}:${ss}</div>
          <div style="font-size:13px;color:${C.text2}">New recording</div>
        </div>
      </div>
      <div style="display:flex;align-items:center;gap:4px;height:96px;${rise(t, a + 0.18, 18)}">${bars}</div>
    </div>
    <div style="display:flex;align-items:center;gap:30px;padding:12px 22px;border-radius:60px;${card()}${rise(t, a + 0.3, 18)}">
      <div style="width:54px;height:54px;border-radius:27px;border:1px solid ${C.border};background:${C.raised};display:flex;align-items:center;justify-content:center;box-sizing:border-box">${I.bookmark(21, C.text)}</div>
      <div style="position:relative;width:78px;height:78px">
        <div style="position:absolute;inset:0;border-radius:39px;border:2px solid ${C.record};opacity:${(1 - ((t / 1.8) % 1)).toFixed(2)};transform:scale(${(1 + 0.3 * ((t / 1.8) % 1)).toFixed(3)})"></div>
        <div style="position:absolute;inset:0;border-radius:39px;background:${C.record};display:flex;align-items:center;justify-content:center"><span style="width:24px;height:24px;border-radius:7px;background:#FFF"></span></div>
      </div>
      <div style="width:54px;height:54px;border-radius:27px;border:1px solid ${C.border};background:${C.raised};display:flex;align-items:center;justify-content:center;box-sizing:border-box">${I.pause(21, C.text)}</div>
    </div>
  </div>`;
}

function tabs(t, active, pressAt) {
  const sc = press(t, pressAt);
  const tab = (label, on, icon) => `<div style="flex:1;height:36px;border-radius:10px;${on ? `background:${C.seg};font-weight:600` : `font-weight:500;color:#D8D6E4`};display:flex;align-items:center;justify-content:center;gap:6px;font-size:14px;${!on && pressAt != null ? `transform:scale(${sc})` : ''}">${icon}${label}</div>`;
  return `<div style="display:flex;border-radius:14px;padding:4px;gap:4px;${card()}">${tab('Transcript', active === 't', '')}${tab('Summary', active === 's', I.sparkle(13, '#7FF2DA'))}</div>`;
}

function noteHeader(t, a, o, extraIcons = true) {
  return `<div style="padding:58px 16px 0;display:flex;justify-content:space-between;align-items:center;${rise(t, a, 18)}">
      ${circleBtn(I.back(20, C.text))}
      ${extraIcons ? `<div style="display:flex;gap:8px">${circleBtn(I.edit(18, C.text))}${circleBtn(I.search(18, C.text))}${circleBtn(I.share(18, C.text))}</div>` : ''}
    </div>
    <div style="padding:14px 20px 0;display:flex;flex-direction:column;gap:14px;${rise(t, a + 0.06, 18)}">
      <div style="display:flex;flex-direction:column;gap:6px">
        <div style="font-size:28px;font-weight:800;letter-spacing:-0.03em;line-height:1.15">${o.title}</div>
        <span style="font-size:13px;color:${C.text2}">${o.meta}</span>
      </div>
      ${tabs(t, o.tab || 't', o.tabPressAt)}
    </div>`;
}

// Transcript screen. segs: [{i, who, color, time, text}], cur: index of the playing line.
function noteScreen(t, o = {}) {
  const a = o.start || 0;
  const rs = o.rowStart == null ? a + 0.12 : o.rowStart;
  const rows = o.segs.map((s, i) => {
    const on = i === o.cur;
    return `<div style="display:flex;flex-direction:column;gap:6px;padding:12px 14px;border-radius:18px;border:1px solid ${on ? C.accent : 'transparent'};background:${on ? C.selected : 'transparent'};${rise(t, rs + i * (o.rowStagger || 0.05), 18)}">
      <span style="display:flex;align-items:center;gap:8px;font-size:12px"><span style="width:22px;height:22px;border-radius:11px;background:${s.color};color:#0A0A12;font-size:11px;font-weight:800;display:flex;align-items:center;justify-content:center">${s.i}</span><span style="font-weight:600;color:#ECEBF2">${s.who}</span><span style="color:${C.text2};font-variant-numeric:tabular-nums">${s.time}</span></span>
      <span style="font-size:15px;line-height:1.5;color:${on ? '#FFFFFF' : C.text2}">${s.text}</span>
    </div>`;
  }).join('');
  const pr = o.progress || 0;
  return `<div style="position:absolute;inset:0;display:flex;flex-direction:column">
    ${noteHeader(t, a, o)}
    <div style="padding:14px 14px 0;display:flex;flex-direction:column;gap:6px;flex-grow:1;overflow:hidden">${rows}</div>
    <div style="margin:0 12px 28px;border-radius:28px;padding:16px 18px;display:flex;flex-direction:column;gap:12px;${card()}${rise(t, a + 0.3, 18)}">
      <div style="height:5px;border-radius:3px;background:${C.seg};position:relative">
        <div style="height:5px;border-radius:3px;background:${C.accent};width:${pr}%"></div>
        <div style="position:absolute;top:-5px;left:${pr}%;margin-left:-7.5px;width:15px;height:15px;border-radius:8px;background:${C.text};border:3px solid ${C.accent};box-sizing:border-box"></div>
      </div>
      <div style="display:flex;justify-content:space-between;align-items:center">
        <span style="font-size:12px;color:${C.text2};font-variant-numeric:tabular-nums;min-width:60px">${o.curTime || ''}</span>
        <div style="display:flex;align-items:center;gap:14px">
          <div style="width:44px;height:44px;display:flex;align-items:center;justify-content:center">${I.rew(22, C.text)}</div>
          <div style="width:58px;height:58px;border-radius:29px;background:${C.accent};display:flex;align-items:center;justify-content:center">${I.pause(22, C.onAccent)}</div>
          <div style="width:44px;height:44px;display:flex;align-items:center;justify-content:center">${I.fwd(22, C.text)}</div>
        </div>
        <div style="min-width:60px;height:34px;border-radius:17px;border:1px solid ${C.border};background:${C.raised};font-size:13px;font-weight:700;display:flex;align-items:center;justify-content:center;box-sizing:border-box">1×</div>
      </div>
    </div>
  </div>`;
}

// Summary tab. items: [{text, meta, at}] where at = time the item gets ticked.
function summaryScreen(t, o = {}) {
  const a = o.start || 0;
  const done = o.items.filter((it) => it.at != null && t >= it.at).length;
  const items = o.items.map((it, i) => {
    const p = it.at == null ? 0 : prog(t, it.at, 0.35);
    const isDone = p > 0;
    const sc = isDone ? (t - it.at < 0.12 ? 1 - 0.04 * easeOut((t - it.at) / 0.12) : 0.96 + 0.04 * prog(t, it.at + 0.12, 0.3)) : 1;
    return `<div style="display:flex;gap:12px;align-items:flex-start;padding:10px 0;${rise(t, a + 0.3 + i * 0.08, 14)}">
      <span style="flex-shrink:0;width:24px;height:24px;border-radius:12px;border:2px solid ${isDone ? C.accent : '#4A4A56'};background:${isDone ? C.accent : 'transparent'};box-sizing:border-box;display:flex;align-items:center;justify-content:center;transform:scale(${sc.toFixed(4)})">${isDone ? check(12, C.onAccent, p) : ''}</span>
      <span style="display:flex;flex-direction:column;gap:3px">
        <span style="font-size:15px;line-height:1.45;color:${isDone ? C.text3 : C.text};text-decoration:${isDone ? 'line-through' : 'none'}">${it.text}</span>
        <span style="font-size:12px;color:${C.text2}">${it.meta}</span>
      </span></div>`;
  }).join('');
  return `<div style="position:absolute;inset:0;display:flex;flex-direction:column">
    ${noteHeader(t, a, { ...o, tab: 's' }, false)}
    <div style="padding:16px 20px 0;display:flex;flex-direction:column;gap:12px;flex-grow:1">
      <div style="border-radius:22px;padding:18px;display:flex;flex-direction:column;gap:8px;${card()}${rise(t, a + 0.14, 18)}">
        <div style="font-size:12px;font-weight:700;letter-spacing:0.1em;text-transform:uppercase;color:${C.accent}">Summary</div>
        <div style="font-size:15px;line-height:1.55;color:#ECEBF2">${o.summary}</div>
      </div>
      <div style="border-radius:22px;padding:18px;display:flex;flex-direction:column;gap:2px;${card()}${rise(t, a + 0.22, 18)}">
        <div style="display:flex;justify-content:space-between;align-items:center;padding-bottom:6px">
          <div style="font-size:12px;font-weight:700;letter-spacing:0.1em;text-transform:uppercase;color:${C.accent}">Action items</div>
          <span style="display:flex;align-items:center;gap:8px;font-size:12px;color:${C.text2};font-variant-numeric:tabular-nums">${done} of ${o.items.length}<span style="width:44px;height:4px;border-radius:2px;background:${C.seg};overflow:hidden"><span style="display:block;height:4px;width:${(done / o.items.length) * 100}%;background:${C.accent}"></span></span></span>
        </div>
        ${items}
      </div>
      <div style="display:flex;align-items:center;gap:8px;font-size:12px;color:${C.text2};padding:2px 4px;${rise(t, a + 0.36, 14)}">${I.lock(13, '#7FF2DA')}Generated on-device with Apple Intelligence</div>
    </div>
    <div style="padding:0 20px 32px;${rise(t, a + 0.42, 14)}">
      <div style="height:56px;border-radius:18px;background:${C.accent};color:${C.onAccent};font-size:17px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:8px">${I.share(18, C.onAccent)}Share summary</div>
    </div>
  </div>`;
}

// Dictionary. typed: text in the field, words: [[text, 'n'|'t', popAt?]], addPressAt.
function dictionaryScreen(t, o = {}) {
  const a = o.start || 0;
  const typed = o.typed || '';
  const caretOn = Math.floor(t * 2.2) % 2 === 0;
  const chips = o.words.map((w, i) => {
    const at = w[2] != null ? w[2] : a + 0.18 + Math.min(i, 8) * 0.03;
    if (t < at) return '';
    const p = prog(t, at, 0.4);
    const sc = w[2] != null ? 0.6 + 0.4 * p + 0.08 * Math.sin(Math.PI * p) : 0.9 + 0.1 * p;
    return `<span style="display:flex;align-items:center;gap:4px;height:40px;padding:0 4px 0 14px;border-radius:20px;background:${w[2] != null ? C.selected : C.surface};border:${w[2] != null ? `1.5px solid ${C.accent}` : `1px solid ${C.border}`};box-sizing:border-box;font-size:15px;opacity:${p.toFixed(3)};transform:scale(${sc.toFixed(4)})">
      <span style="width:8px;height:8px;border-radius:4px;background:${w[1] === 'n' ? '#FFB86B' : '#A9B4FF'};margin-right:4px"></span>${w[0]}
      <span style="width:32px;height:32px;display:flex;align-items:center;justify-content:center">${I.x(12, C.text3)}</span></span>`;
  }).join('');
  const sc = press(t, o.addPressAt);
  return `<div style="position:absolute;inset:0;display:flex;flex-direction:column">
    <div style="padding:58px 16px 0;${rise(t, a, 18)}">${circleBtn(I.back(20, C.text))}</div>
    <div style="padding:14px 20px 0;display:flex;flex-direction:column;gap:6px;${rise(t, a + 0.05, 18)}">
      <div style="font-size:32px;font-weight:800;letter-spacing:-0.03em">Custom dictionary</div>
      <div style="font-size:15px;line-height:1.5;color:${C.text2}">Add names, jargon and acronyms so Murmur spells them right every time.</div>
    </div>
    <div style="padding:18px 20px 0;display:flex;gap:8px;${rise(t, a + 0.1, 18)}">
      <div style="flex-grow:1;display:flex;align-items:center;height:50px;padding:0 14px;border-radius:16px;background:${C.surface};border:1.5px solid ${C.accent};box-sizing:border-box;font-size:16px">
        ${typed ? `<span>${typed}</span>` : `<span style="color:${C.text3}">Add a word or phrase</span>`}${o.focused ? `<span style="width:2px;height:20px;background:${C.accent};margin-left:1px;opacity:${caretOn ? 1 : 0}"></span>` : ''}
      </div>
      <div style="height:50px;padding:0 18px;border-radius:16px;background:${C.accent};color:${C.onAccent};font-size:15px;font-weight:700;display:flex;align-items:center;opacity:${typed ? 1 : 0.45};transform:scale(${sc.toFixed(4)})">Add</div>
    </div>
    <div style="padding:22px 20px 0;display:flex;justify-content:space-between;align-items:baseline;${rise(t, a + 0.14, 18)}">
      <div style="font-size:12px;font-weight:700;color:${C.text2};letter-spacing:0.1em;text-transform:uppercase">Your words</div>
      <span style="font-size:13px;color:${C.text2}">${o.words.filter((w) => w[2] == null || t >= w[2]).length} words</span>
    </div>
    <div style="padding:12px 20px 0;display:flex;flex-wrap:wrap;gap:8px">${chips}</div>
    <div style="margin:auto 20px 34px;display:flex;gap:14px;padding:16px;border-radius:20px;${card()}${rise(t, a + 0.3, 18)}">
      <div style="display:flex;flex-direction:column;gap:6px;font-size:13px;color:${C.text2}">
        <span style="display:flex;gap:10px"><span style="width:8px;height:8px;border-radius:4px;background:#FFB86B;margin-top:5px"></span>Names</span>
        <span style="display:flex;gap:10px"><span style="width:8px;height:8px;border-radius:4px;background:#A9B4FF;margin-top:5px"></span>Terms</span>
      </div>
      <div style="font-size:13px;line-height:1.5;color:${C.text2}">Words apply to new transcriptions. Use Find &amp; replace to fix older notes.</div>
    </div>
  </div>`;
}

export { libraryScreen, recordingScreen, noteScreen, summaryScreen, dictionaryScreen };
