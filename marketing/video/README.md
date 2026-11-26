# Murmur TikTok reels

Motion-design reels for TikTok, built with Remotion (React). Every frame is a pure function of the frame number. No device footage: the app screens are vector recreations of `docs/design/iphone/*.dc.html`, coloured from `Sources/MurmurUI/Theme/MurmurTheme.swift`. Music and sound effects are synthesised by `tools/make-audio.mjs` (original, no samples).

Two cuts of each reel:

- Silent (music and sfx only): `out/<id>.mp4`, 20.0 s, storyboard timing.
- Voiced: `out/<id>-vo.mp4`, 20.7 to 23.5 s, scenes timed to a voiceover (edge-tts neural voice `en-US-AndrewNeural`, rate +8%). The music bed ducks 10 dB under the voice; the mix is loudness-normalised to -16 LUFS integrated, true peak -1.5 dBTP.

Video: 1080 × 1920, 60 fps, H.264 yuv420p (bt709, CRF 16). Audio: AAC stereo 48 kHz.

## Files

- `storyboards.md`: scene list with frame ranges, silent and voiced (source of truth for timing).
- `src/config.js`: all copy, prices, colours, hooks, voiceover script (`VO`), voice placement (`VO_PLACE`), voice settings, sound cues and scene boundaries. Revisions are one-line edits here.
- `src/timeline.js`: builds the silent or voiced timeline (scene lengths, line starts, sfx remapping).
- `src/vo-durations.js`: generated clip lengths, read by the timeline.
- `src/lib.js`, `src/screens.js`, `src/reels.js`: motion helpers, app screens, scene renderers. `src/Reel.jsx` / `src/Root.jsx`: Remotion compositions `r1a` … `r5b` and `r1a-vo` … `r5b-vo`.
- `launch-motion/`: the motion skill these reels follow.

## Re-render

```
cd marketing/video
npm install
npx remotion browser ensure                 # one-time headless Chrome download

# voiceover (only when the script or voice changes); sends only the script lines to Microsoft's speech service
py -m venv tools/.venv
tools/.venv/Scripts/python -m pip install edge-tts
node tools/make-vo.mjs                      # public/vo/*.wav + src/vo-durations.js

npm run audio                               # public/audio: silent beds and voiced mixes (ducked, loudnormed)
node tools/render-all.mjs                   # 8 silent reels -> out/<id>.mp4
node tools/render-all.mjs --vo              # 8 voiced reels -> out/<id>-vo.mp4  (or name ids: r1a-vo r2b ...)
node tools/render-all.mjs --stills r1a-vo   # stills at every scene boundary -> out/stills/
node tools/contact.mjs r1a-vo 5             # contact sheet of those stills
node tools/verify.mjs                       # ffprobe checks + start/middle/end frames -> out/preview/
npm run studio                              # live preview in the browser
```

## Reels

| File | Reel | Hook | Length |
|---|---|---|---|
| `r1a.mp4` / `r1a-vo.mp4` | R1 privacy | "Your transcription app has your voicemails." | 20.0 s / 22.6 s |
| `r1b.mp4` / `r1b-vo.mp4` | R1 privacy | "Where did your last voice memo actually go?" | 20.0 s / 22.6 s |
| `r2a.mp4` / `r2a-vo.mp4` | R2 price | "Transcription shouldn't be rent." | 20.0 s / 23.5 s |
| `r2b.mp4` / `r2b-vo.mp4` | R2 price | "I stopped paying monthly to be transcribed." | 20.0 s / 23.5 s |
| `r4a.mp4` / `r4a-vo.mp4` | R4 summary | "I talked for 4 minutes and got this." | 20.0 s / 20.9 s |
| `r4b.mp4` / `r4b-vo.mp4` | R4 summary | "My voice memo, before and after." | 20.0 s / 20.9 s |
| `r5a.mp4` / `r5a-vo.mp4` | R5 dictionary | "It spelled my boss's name wrong. Once." | 20.0 s / 20.7 s |
| `r5b.mp4` / `r5b-vo.mp4` | R5 dictionary | "Teach your transcription app a word." | 20.0 s / 20.7 s |

R3 (airplane mode) and R6 (import) are not made here: they need real device recordings.

Before posting, check each reel's claims against the app (see `../tiktok-reels.md`) and keep prices in `config.js` in step with App Store Connect. The voice is an AI voice; follow TikTok's AI-generated content labelling if it applies.
