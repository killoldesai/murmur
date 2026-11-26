// Builds the scene timeline for a reel. Silent: the storyboard scenes as-is.
// Voiced: each scene keeps its storyboard length unless its voice lines need more room; scenes and
// lines snap to the 60 fps frame grid. Scene renderers keep working in "storyboard time" (the
// silent timeline); `S.end` and `S.L()` tell them where the voiced scene ends and lines start.
import { FPS, SCENES, VO_PLACE, VO_GAP, VO_TAIL, VO_END_TAIL } from './config.js';
import { VO_DURATIONS } from './vo-durations.js';

const snap = (s) => Math.round(s * FPS) / FPS;

export function buildTimeline(reel, variant, voiced) {
  const scenes = [];
  const lines = [];
  let cursor = 0;
  for (const [name, a, b] of SCENES[reel]) {
    const origDur = b - a;
    let dur = origDur;
    const L = {};
    if (voiced) {
      const spec = VO_PLACE[reel][name];
      const list = Array.isArray(spec) ? spec : spec.lines;
      const floor = Array.isArray(spec) ? origDur : spec.min;
      let at = 0;
      for (const [idRaw, minAt] of list) {
        const id = idRaw === 'hook' ? `hook${variant.toUpperCase()}` : idRaw;
        // Hook length uses the longer of A and B so both variants share the body timing.
        const d = idRaw === 'hook' ? Math.max(VO_DURATIONS[`${reel}-hookA`], VO_DURATIONS[`${reel}-hookB`]) : VO_DURATIONS[`${reel}-${id}`];
        const own = VO_DURATIONS[`${reel}-${id}`];
        const start = snap(Math.max(minAt, at ? at + VO_GAP : 0));
        L[idRaw] = start;
        lines.push({ id, file: `vo/${reel}-${id}.wav`, start: cursor + start, dur: own });
        at = start + d;
      }
      dur = Math.max(floor, at + (name === 'end' ? VO_END_TAIL : VO_TAIL));
    }
    dur = snap(dur);
    scenes.push({ name, origStart: a, origEnd: b, start: cursor, end: cursor + dur, dur, L });
    cursor = snap(cursor + dur);
  }
  return { scenes, lines, duration: cursor, frames: Math.round(cursor * FPS) };
}

// Scene context passed to renderers, in storyboard time.
export function sceneContext(sc, voiced) {
  return {
    voiced,
    end: sc.origStart + sc.dur,
    L: (id, dflt) => (voiced && sc.L[id] != null ? sc.origStart + sc.L[id] : dflt),
  };
}

// Map a storyboard-time sound cue into the timeline. Cues in the last 0.2 s of a scene stay pinned to its end.
export function mapCue(tl, c) {
  for (const sc of tl.scenes) {
    if (c >= sc.origStart && c < sc.origEnd) {
      return c > sc.origEnd - 0.2 ? sc.end - (sc.origEnd - c) : sc.start + (c - sc.origStart);
    }
  }
  return c;
}
