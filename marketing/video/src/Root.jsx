import React from 'react';
import { Composition } from 'remotion';
import { FPS, WIDTH, HEIGHT } from './config.js';
import { Reel, reelFrames } from './Reel.jsx';

const IDS = ['r1', 'r2', 'r4', 'r5'];

// r1a ... r5b: silent cuts (storyboard timing). r1a-vo ... r5b-vo: voiced cuts (timed to the voice).
export function Root() {
  return (
    <>
      {IDS.flatMap((reel) => ['a', 'b'].flatMap((variant) => [false, true].map((voiced) => (
        <Composition
          key={reel + variant + voiced}
          id={`${reel}${variant}${voiced ? '-vo' : ''}`}
          component={Reel}
          durationInFrames={reelFrames(reel, variant, voiced)}
          fps={FPS}
          width={WIDTH}
          height={HEIGHT}
          defaultProps={{ reel, variant, voiced }}
        />
      ))))}
    </>
  );
}
