# Murmur TikTok reels: scripts and tracking

Rules for all reels: 9:16, 1080x1920, 15 to 25 s. Murmur dark theme, flat shapes only (no gradients, glows, blur). Waveform is the hero. Burned-in captions. Hook inside 1.5 s. One CTA at the end: "Murmur. Link in bio." Only claim what the app does today: audio and text stay on the device, no account; summaries need Apple Intelligence; free users see the first 2 minutes of each note. Name no competitor. Disclose paid creator posts (#ad).

Source of UI footage: simulator screenshots from CI (`ci-results` branch), real screen recordings from a device where marked REAL.

Each reel has two hook variants (A/B). Same body, different first 2 s.

---

## R1. Where does your voice memo go? (privacy)
- Hook A: "Your transcription app has your voicemails."
- Hook B: "Where did your last voice memo actually go?"
- 0-2 s: big kinetic text over a flat waveform.
- 2-8 s: waveform leaves a phone icon, hops across three generic server boxes, a "stored" counter ticks up.
- 8-14 s: rewind. Same waveform stays inside the phone, turns into text lines. Caption: "Murmur: audio and text never leave your device."
- 14-18 s: app screen, Record button press (scale 0.96). End card: "No account. No upload."
- Caption: "Not every transcription app works this way. Murmur does. #privacy #voicenotes #iphoneapps"
- Pinned comment: "Would you trust a cloud app with your therapy session notes?"

## R2. Transcription shouldn't be rent (price)
- Hook A: "Transcription shouldn't be rent."
- Hook B: "I stopped paying monthly to be transcribed."
- 0-3 s: a subscription ticker counts up month by month.
- 3-10 s: three plan cards slide in: $19.99/yr (3-day trial), $39.99 lifetime, $3.99/mo. Say all three, plainly.
- 10-16 s: Lifetime card highlighted. Caption: "Pay once if you want to."
- End: app icon, "Murmur. Link in bio."
- Update prices here if App Store Connect prices change.
- Caption: "Pick the plan that fits you. #subscriptionfatigue #productivity"

## R3. Airplane mode test (REAL)
- Hook A: "Turn on airplane mode. It still works."
- Hook B: "Transcribing a 20 minute meeting with no internet."
- 0-3 s: real screen recording, Control Center, airplane mode on.
- 3-14 s: import audio file, progress ring, transcript fills in, timestamps visible.
- 14-18 s: caption "No internet. No upload." (model must already be downloaded; say "after the one-time model download" in the caption).
- Caption: "Speech model downloads once, then everything runs on your iPhone. #offline #ai"

## R4. Messy talk to clean notes (summary)
- Hook A: "I talked for 4 minutes and got this."
- Hook B: "My voice memo, before and after."
- 0-3 s: tangled waveform.
- 3-10 s: waveform morphs into timestamped lines.
- 10-16 s: Summary tab, action items tick off.
- 16-19 s: small caption "Summaries need Apple Intelligence."
- Caption: "Meeting, lecture or bullet points. #notes #meetings"

## R5. The name it got wrong once (dictionary)
- Hook A: "It spelled my boss's name wrong. Once."
- Hook B: "Teach your transcription app a word."
- 0-4 s: transcript with a misspelled name highlighted.
- 4-10 s: Dictionary screen, add the word.
- 10-16 s: next recording, name spelled right, check mark animation.
- Caption: "Add names and jargon to your Dictionary. #productivity #voicetotext"

## R6. Import anything (REAL for the final check)
- Hook A: "Your camera roll is full of videos you can't search."
- Hook B: "That lecture video? Make it text."
- 0-4 s: grid of video and audio files.
- 4-10 s: files drop onto Murmur, queue list, progress.
- 10-16 s: transcript opens, tap a line to play from it.
- Caption: "Voice Memos, videos, lectures. #study #students"

---

## Posting schedule (weeks 1-2)
Day 1 R1-A, Day 2 R1-B, Day 3 R2-A, Day 4 R2-B, Day 5 R3-A, then continue. 1 to 2 posts a day. Post at 12:00 and 19:00 US Eastern for the first test, then use TikTok's audience activity chart.

## Tracking sheet (copy into a spreadsheet)
| Date | Reel | Hook | Views | 3 s hold % | Completion % | Shares | Saves | Profile clicks | Link clicks | Installs | Trials | Decision |
|---|---|---|---|---|---|---|---|---|---|---|---|---|

Decision rules: kill under 25% 3-second hold after 48 h. Boost (Spark Ad, $20-50/day) the top 20% by completion plus shares and saves. Compare angles: privacy (R1, R3), price (R2), productivity (R4-R6).

## Setup checklist
- [ ] TikTok and Instagram accounts, link in bio to the App Store page (or landing page `docs/`)
- [ ] One campaign link per reel for install attribution
- [ ] App Store Connect custom product pages: privacy, price, productivity
- [ ] Device recordings for R3 and R6, Watch footage once the Watch device test passes
- [ ] 10 to 20 micro-creators, free lifetime code, brief = R1, R3, R5
- [ ] Review each reel's claims against the app before posting
- [ ] Log in to viraladlibrary.com, save 15 top TikTok ads for voice, notes, transcription and privacy, and update hooks from them
