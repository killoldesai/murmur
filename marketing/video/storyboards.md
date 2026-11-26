# Murmur TikTok reels: storyboards

Silent cuts: 20.0 s · 1080 × 1920 · 60 fps · 1200 frames (voiced cuts: see "Voiced cuts" below). Two hook variants per reel (A/B) change only Scene 1; scenes 2 to 5 are identical.
TikTok safe zone: key content stays between y 150 and y 1540 (out of the top 150 px and bottom 380 px), and clear of the right-hand button rail below y 900.
Copy, numbers, colours and timings live in `src/config.js`.

Shared rules: entrances spring (damping 14, ~30 frames) with 2 to 4 frame offsets; exits ease-in at ~60% of the entrance; taps use a touch cursor on a quadratic arc with a small overshoot, then press scale 1 → 0.96 → 1 over 8 frames; one camera container per scene with an ease-in-out micro push; captions sit on a HUD layer above the camera; important text stays at least 90 frames.

---

## Voiced cuts (`-vo`)

Same scenes, same on-screen content, timed to a voiceover (edge-tts `en-US-AndrewNeural`, rate +8%). Each scene keeps its silent length unless its lines need more; lines snap to the 60 fps grid, captions land on the first word, the hook line starts at 0.10 s. The hook scene uses the longer of the A/B lines so both variants share the body timing. Script and placement: `VO` and `VO_PLACE` in `src/config.js`; computed by `src/timeline.js`.

**R1 voiced** — 22.57 s, 1354 frames. Hook 0–146, Upload 146–506, Rewind 506–966, Record 966–1146, End 1146–1354.
- 0.10 hook A "Your transcription app has your voicemails." / B "Where did your last voice memo actually go?"
- 2.48 "Cloud apps upload your audio." · 5.43 "And copies end up on servers."
- 9.83 "With Murmur, your audio and text never leave your device." · 13.03 "iCloud sync is optional, and off until you turn it on."
- 16.20 "No account. No uploads." · 19.55 "Murmur is on the App Store. Link in bio."

**R2 voiced** — 23.52 s, 1411 frames. Hook 0–132, Ticker 132–374, Plans 374–898, Lifetime 898–1171, End 1171–1411.
- 0.10 hook A "Transcription shouldn't be rent." / B "I stopped paying monthly to be transcribed."
- 2.30 "Three ninety-nine a month, for two years, is ninety-five seventy-six."
- 6.33 "Murmur Pro has three plans." · 8.05 "Nineteen ninety-nine a year, with a three-day free trial. Thirty-nine ninety-nine, once. Or three ninety-nine a month."
- 15.07 "Pay once, if you want to." · 16.50 "The free plan shows the first two minutes of each note." (the free-plan note moves to the Lifetime scene in this cut)
- 19.97 CTA.

**R4 voiced** — 20.93 s, 1256 frames. Hook 0–144, Tangle 144–296, Transcript 296–656, Summary 656–1046, End 1046–1256.
- 0.10 hook A "I talked for four minutes and got this." / B "My voice memo, before and after."
- 2.48 "Before: four minutes of thinking out loud." · 5.53 "After: every word, with timestamps."
- 11.02 "Plus a summary and a to-do list." · 13.13 "Summaries need Apple Intelligence." · 17.88 CTA.

**R5 voiced** — 20.72 s, 1243 frames. Hook 0–163, Wrong 163–343, Dictionary 343–673, Next 673–1033, End 1033–1243.
- 0.10 hook A "It spelled my boss's name wrong. Once." / B "Teach your transcription app a word."
- 2.83 "It wrote her name the way it sounds." · 5.83 "So add it to your Dictionary, once."
- 11.37 "Next recording, Murmur knows the word." · 13.52 "Dictionary words guide new transcriptions." · 17.67 CTA.
- In this cut the corrected note appears 0.8 s earlier than in the silent cut (12.12 s, frame 727), before "Murmur knows" is spoken (about 12.30 s); the check badge and its chime move with it (`R5_VO_SHIFT`, `CUES_VO` in config.js).

---

## R1 · Where does your voice memo go? (privacy)

Total 120 + 360 + 360 + 180 + 180 = 1200 frames.

**Scene 1 · Hook (hook)** — 0.0–2.0 s, frames 0–120
- On screen: hook text, word by word. A: "Your transcription app has your voicemails." B: "Where did your last voice memo actually go?" Live flat waveform below.
- Motion: words spring in 3 frames apart; waveform bars breathe; text exits ease-in at frame 108.
- Camera: push 100% → 103%.

**Scene 2 · Upload (problem)** — 2.0–8.0 s, frames 120–480
- On screen: phone glyph at the bottom, three generic "Server" boxes in a row. A waveform chip leaves the phone and hops box to box; each box keeps a copy. Counter "Copies on servers 0 → 3". Captions: "Cloud apps upload your audio." then "Copies end up on servers."
- Motion: boxes stagger in; chip travels on arcs (ease-in-out), each landing pops the box and counts up over ~1 s.
- Camera: slow push 100% → 104%.

**Scene 3 · Rewind (fix)** — 8.0–14.0 s, frames 480–840
- On screen: "Rewind" badge; chip runs back, counter 3 → 0, servers exit. Phone grows to centre; its waveform turns into transcript lines; "Stays on your iPhone" chip. Caption: "Murmur: audio and text never leave your device." Small: "iCloud sync is optional and off until you turn it on."
- Motion: reverse path, counter down over ~1 s ease-out, servers exit ease-in, lines stagger in.
- Camera: push 100% → 105% on the phone.

**Scene 4 · Record (fix)** — 14.0–17.0 s, frames 840–1020
- On screen: Library screen in a phone. Touch cursor arcs to the Record button, press, Recording screen with live waveform. Caption: "No account. No uploads."
- Motion: cursor arc with overshoot, press 0.96, screen swap with rise.
- Camera: push 100% → 104%.

**Scene 5 · End card (payoff)** — 17.0–20.0 s, frames 1020–1200
- On screen: icon, "Murmur", "Available on the App Store", "Link in bio" pill, "Audio never leaves your device".
- Motion: stack springs in with offsets, slow drift.
- Camera: push 100% → 103%.

## R2 · Transcription shouldn't be rent (price)

Total 120 + 210 + 330 + 300 + 240 = 1200 frames.

**Scene 1 · Hook** — 0.0–2.0 s, frames 0–120
- On screen: A: "Transcription shouldn't be rent." B: "I stopped paying monthly to be transcribed." Waveform below.
- Motion / camera: as R1.

**Scene 2 · Ticker (problem)** — 2.0–5.5 s, frames 120–330
- On screen: 24 month tiles in a 6 × 4 grid fill one by one; month counter 1 → 24 and total $3.99 → $95.76. Caption: "$3.99 a month for 2 years = $95.76".
- Motion: tiles stagger, counters ease-out over ~1.2 s, then hold.
- Camera: push 100% → 104%.

**Scene 3 · Plans (fix)** — 5.5–11.0 s, frames 330–660
- On screen: three plan cards: Yearly $19.99 "3-day free trial", Lifetime $39.99 "Pay once", Monthly $3.99 "Cancel anytime". Caption: "Murmur Pro. Three plans." Small: "Free plan: record and transcribe, read the first 2 minutes of each note." and "App Store shows your local price."
- Motion: cards spring in from below, 4 frames apart.
- Camera: push 100% → 103%.

**Scene 4 · Lifetime (fix)** — 11.0–16.0 s, frames 660–960
- On screen: cursor taps Lifetime; it turns selected (accent border), others dim. Caption: "Pay once if you want to."
- Motion: cursor arc, press, highlight.
- Camera: push toward the Lifetime card 100% → 107%.

**Scene 5 · End card** — 16.0–20.0 s, frames 960–1200.

## R4 · Messy talk to clean notes (summary)

Total 120 + 120 + 360 + 390 + 210 = 1200 frames.

**Scene 1 · Hook** — 0.0–2.0 s, frames 0–120
- A: "I talked for 4 minutes and got this." B: "My voice memo, before and after."

**Scene 2 · Tangle (problem)** — 2.0–4.0 s, frames 120–240
- On screen: four tangled coloured wave lines. Caption: "Before: 4 minutes of thinking out loud."
- Motion: lines jitter and cross. Camera: push 100% → 104%.

**Scene 3 · Transcript (fix)** — 4.0–10.0 s, frames 240–600
- On screen: lines flatten into rows; Note screen with timestamped lines; playing line moves down. Caption: "After: every word, with timestamps."
- Motion: rows stagger in; highlight steps every ~1.2 s. Camera: push 100% → 104%.

**Scene 4 · Summary (fix)** — 10.0–16.5 s, frames 600–990
- On screen: cursor taps the Summary tab; summary card and three action items tick off one by one. Caption: "Plus a summary and a to-do list." Small: "Summaries need Apple Intelligence." and "Full notes over 2 minutes need Pro."
- Motion: tab press, cards rise, checks draw, counter 0 → 3. Camera: push 100% → 104%.

**Scene 5 · End card** — 16.5–20.0 s, frames 990–1200, small Apple Intelligence caption kept.

## R5 · The name it got wrong once (dictionary)

Total 120 + 180 + 330 + 360 + 210 = 1200 frames.

**Scene 1 · Hook** — 0.0–2.0 s, frames 0–120
- A: "It spelled my boss's name wrong. Once." B: "Teach your transcription app a word."

**Scene 2 · Misspelled (problem)** — 2.0–5.0 s, frames 120–300
- On screen: Note screen, "Shivon" highlighted in red twice. Caption: "“Shivon”? It’s Siobhan."
- Camera: push 100% → 104%.

**Scene 3 · Dictionary (fix)** — 5.0–10.5 s, frames 300–630
- On screen: Custom dictionary screen; "Siobhan" typed letter by letter; cursor taps Add; new chip pops in first. Caption: "Add it to your Dictionary once."
- Motion: typing, press, chip spring. Camera: push 100% → 104%.

**Scene 4 · Next recording (fix)** — 10.5–16.5 s, frames 630–990
- On screen: Recording screen with live waveform, then the new note with "Siobhan" spelled right and a self-drawing check. Caption: "Next recording: Siobhan." Small: "Dictionary words guide new transcriptions."
- Camera: push 100% → 104%.

**Scene 5 · End card** — 16.5–20.0 s, frames 990–1200.
