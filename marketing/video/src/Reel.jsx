import React, { useEffect, useState } from 'react';
import { AbsoluteFill, Audio, Sequence, continueRender, delayRender, staticFile, useCurrentFrame } from 'remotion';
import { FPS, COLORS } from './config.js';
import { REELS } from './reels.js';
import { buildTimeline, sceneContext } from './timeline.js';

const WEIGHTS = [200, 300, 400, 500, 600, 700, 800];

// Load Inter before frame 0 (no fallback font ever renders).
function useFonts() {
  const [handle] = useState(() => delayRender('Loading Inter'));
  useEffect(() => {
    Promise.all(WEIGHTS.map((w) => new FontFace('Inter', `url(${staticFile(`fonts/inter-latin-${w}-normal.woff2`)})`, { weight: String(w) }).load()))
      .then((faces) => { faces.forEach((f) => document.fonts.add(f)); return document.fonts.ready; })
      .then(() => continueRender(handle))
      .catch((e) => { console.error(e); });
  }, [handle]);
}

// Renders one scene. Scene code works in storyboard time, so map the local frame onto it.
function SceneView({ reel, sc, variant, voiced }) {
  const t = sc.origStart + useCurrentFrame() / FPS;
  const html = REELS[reel][sc.name](t, variant, sceneContext(sc, voiced));
  return <div style={{ position: 'absolute', inset: 0, overflow: 'hidden' }} dangerouslySetInnerHTML={{ __html: html }} />;
}

export function Reel({ reel, variant, voiced }) {
  useFonts();
  const tl = buildTimeline(reel, variant, voiced);
  return (
    <AbsoluteFill style={{ background: COLORS.bg, fontFamily: 'Inter', color: COLORS.text, fontFeatureSettings: '"cv11"' }}>
      {tl.scenes.map((sc) => {
        const from = Math.round(sc.start * FPS);
        return (
          <Sequence key={sc.name} from={from} durationInFrames={Math.round(sc.end * FPS) - from} name={sc.name}>
            <SceneView reel={reel} sc={sc} variant={variant} voiced={voiced} />
          </Sequence>
        );
      })}
      <Audio src={staticFile(voiced ? `audio/${reel}${variant}-vo.wav` : `audio/${reel}.wav`)} />
    </AbsoluteFill>
  );
}

export const reelFrames = (reel, variant, voiced) => buildTimeline(reel, variant, voiced).frames;
