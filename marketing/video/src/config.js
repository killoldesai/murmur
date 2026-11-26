// One place for copy, numbers, colours and timings. Edit here for revisions.
// Colours come from Sources/MurmurUI/Theme/MurmurTheme.swift.

export const FPS = 60;
export const WIDTH = 1080;
export const HEIGHT = 1920;
export const DURATION_S = 20;

export const COLORS = {
  bg: '#111116', surface: '#1C1C23', panel: '#16161C', raised: '#26262E', border: '#2A2A33',
  accent: '#5EE0C6', onAccent: '#06231E', selected: '#16302B', record: '#FF5A6E',
  text: '#F4F3F8', text2: '#B9B7C8', text3: '#8F8D9C', seg: '#2E2E38',
  iconBg: '#17161B',
  orange: '#FFB86B', lilac: '#A9B4FF', pink: '#FF8FA3', sky: '#8FD3FF',
};

export const PRICES = {
  monthly: '$3.99', yearly: '$19.99', lifetime: '$39.99', trialDays: 3,
  monthlyValue: 3.99, months: 24,
};

export const END_CARD = {
  name: 'Murmur',
  store: 'Available on the App Store',
  cta: 'Link in bio',
  privacy: 'Audio never leaves your device',
};

// Hooks: [brackets] mark accent words.
export const HOOKS = {
  r1: { a: 'Your transcription app has your [voicemails.]', b: 'Where did your last voice memo [actually] go?' },
  r2: { a: 'Transcription shouldn’t be [rent.]', b: 'I stopped paying [monthly] to be transcribed.' },
  r4: { a: 'I talked for 4 minutes and got [this.]', b: 'My voice memo, [before] and [after.]' },
  r5: { a: 'It spelled my boss’s name wrong. [Once.]', b: 'Teach your transcription app [a word.]' },
};

export const COPY = {
  r1: {
    upload: 'Cloud apps [upload] your audio.',
    copies: 'Copies end up on [servers.]',
    counter: 'Copies on servers',
    server: 'Server',
    rewind: 'Rewind',
    local: 'Murmur: audio and text [never leave] your device.',
    localNote: 'iCloud sync is optional and off until you turn it on.',
    stays: 'Stays on your iPhone',
    lines: ['Pick up milk and the dry cleaning.', 'Call the vet about Friday.', 'Idea: a photo wall in the hallway.'],
    record: 'No account. No [uploads.]',
  },
  r2: {
    ticker: '$3.99 a month for 2 years = [$95.76]',
    months: 'Months',
    total: 'Paid so far',
    plans: 'Murmur Pro. [Three] plans.',
    freeNote: 'Free plan: record and transcribe, read the first 2 minutes of each note.',
    localPrice: 'App Store shows your local price.',
    once: 'Pay [once] if you want to.',
    cards: [
      { id: 'yearly', name: 'Yearly', sub: '3-day free trial', price: '$19.99', per: 'a year', badge: 'BEST VALUE' },
      { id: 'lifetime', name: 'Lifetime', sub: 'Pay once, yours forever', price: '$39.99', per: 'once', badge: 'NO SUBSCRIPTION' },
      { id: 'monthly', name: 'Monthly', sub: 'Cancel anytime', price: '$3.99', per: 'a month', badge: '' },
    ],
  },
  r4: {
    before: 'Before: 4 minutes of [thinking out loud.]',
    after: 'After: every word, with [timestamps.]',
    summary: 'Plus a [summary] and a [to-do list.]',
    aiNote: 'Summaries need Apple Intelligence.',
    proNote: 'Full notes over 2 minutes need Pro.',
    title: 'Monday plan',
    meta: 'Nov 24 · 4:02 · 1 speaker',
    who: 'Sam',
    segs: [
      ['00:00', 'Okay, so this week. The client deck is due Thursday, that’s the big one.'],
      ['00:41', 'I still need to book a venue for the team offsite, ideally this week.'],
      ['01:18', 'And I keep forgetting to send Dana the March invoice. Do that today.'],
      ['02:47', 'Okay. Deck first, then the venue, then everything else.'],
    ],
    summaryText: 'Three priorities this week: finish the client deck by Thursday, book the offsite venue, and send Dana the March invoice today.',
    items: [
      ['Send Dana the March invoice', 'Today'],
      ['Finish the client deck', 'By Thursday'],
      ['Book the team offsite venue', 'This week'],
    ],
  },
  r5: {
    wrong: '“Shivon”? It’s [Siobhan.]',
    add: 'Add it to your [Dictionary] once.',
    next: 'Next recording: [Siobhan.]',
    note: 'Dictionary words guide new transcriptions.',
    word: 'Siobhan',
    misspelled: 'Shivon',
    title: 'Weekly check-in',
    meta: 'Nov 24 · 12:40 · 2 speakers',
    newTitle: 'Project update',
    newMeta: 'Nov 25 · 0:09 · 1 speaker',
  },
};

// Sound cues (seconds) per reel, shared by both hook variants. Used by tools/make-audio.mjs.
export const CUES = {
  r1: [[0.05, 'pop'], [1.9, 'whoosh'], [3.3, 'pop'], [4.4, 'pop'], [5.5, 'pop'], [7.9, 'whoosh'], [8.1, 'rewind'], [10.0, 'chime'], [13.9, 'whoosh'], [15.0, 'click'], [16.9, 'whoosh'], [17.2, 'chime']],
  r2: [[0.05, 'pop'], [1.9, 'whoosh'], ...Array.from({ length: 24 }, (_, i) => [2.3 + i * 0.05, 'tick']), [5.4, 'whoosh'], [5.7, 'pop'], [5.77, 'pop'], [5.84, 'pop'], [11.85, 'click'], [12.0, 'chime'], [15.9, 'whoosh'], [16.2, 'chime']],
  r4: [[0.05, 'pop'], [1.9, 'whoosh'], [3.9, 'whoosh'], [10.95, 'click'], [12.4, 'chime'], [13.4, 'chime'], [14.4, 'chime'], [16.4, 'whoosh'], [16.7, 'chime']],
  r5: [[0.05, 'pop'], [1.9, 'whoosh'], [4.9, 'whoosh'], ...Array.from({ length: 7 }, (_, i) => [5.9 + i * 0.16, 'key']), [7.5, 'click'], [7.6, 'pop'], [10.4, 'whoosh'], [12.2, 'whoosh'], [13.0, 'chime'], [16.4, 'whoosh'], [16.7, 'chime']],
};

// Voiceover (edge-tts). `say` is what the voice reads; each line is one clip, placed in the scene named.
// Spoken text repeats only claims already on screen. tools/make-vo.mjs renders public/vo/<reel>-<id>.mp3.
export const VOICE = { name: 'en-US-AndrewNeural', rate: '+8%', pitch: '+0Hz' };
export const VO = {
  r1: [
    { id: 'hookA', scene: 'hook', say: 'Your transcription app has your voicemails.' },
    { id: 'hookB', scene: 'hook', say: 'Where did your last voice memo actually go?' },
    { id: 'upload', scene: 'upload', say: 'Cloud apps upload your audio.' },
    { id: 'copies', scene: 'upload', say: 'And copies end up on servers.' },
    { id: 'local', scene: 'rewind', say: 'With Murmur, your audio and text never leave your device.' },
    { id: 'icloud', scene: 'rewind', say: 'iCloud sync is optional, and off until you turn it on.' },
    { id: 'record', scene: 'record', say: 'No account. No uploads.' },
    { id: 'cta', scene: 'end', say: 'Murmur is on the App Store. Link in bio.' },
  ],
  r2: [
    { id: 'hookA', scene: 'hook', say: 'Transcription shouldn’t be rent.' },
    { id: 'hookB', scene: 'hook', say: 'I stopped paying monthly to be transcribed.' },
    { id: 'ticker', scene: 'ticker', say: 'Three ninety-nine a month, for two years, is ninety-five seventy-six.' },
    { id: 'plans', scene: 'plans', say: 'Murmur Pro has three plans.' },
    { id: 'prices', scene: 'plans', say: 'Nineteen ninety-nine a year, with a three-day free trial. Thirty-nine ninety-nine, once. Or three ninety-nine a month.' },
    { id: 'free', scene: 'plans', say: 'The free plan shows the first two minutes of each note.' },
    { id: 'once', scene: 'lifetime', say: 'Pay once, if you want to.' },
    { id: 'cta', scene: 'end', say: 'Murmur is on the App Store. Link in bio.' },
  ],
  r4: [
    { id: 'hookA', scene: 'hook', say: 'I talked for four minutes and got this.' },
    { id: 'hookB', scene: 'hook', say: 'My voice memo, before and after.' },
    { id: 'before', scene: 'tangle', say: 'Before: four minutes of thinking out loud.' },
    { id: 'after', scene: 'transcript', say: 'After: every word, with timestamps.' },
    { id: 'summary', scene: 'summary', say: 'Plus a summary and a to-do list.' },
    { id: 'ai', scene: 'summary', say: 'Summaries need Apple Intelligence.' },
    { id: 'cta', scene: 'end', say: 'Murmur is on the App Store. Link in bio.' },
  ],
  r5: [
    { id: 'hookA', scene: 'hook', say: 'It spelled my boss’s name wrong. Once.' },
    { id: 'hookB', scene: 'hook', say: 'Teach your transcription app a word.' },
    { id: 'wrong', scene: 'wrong', say: 'It wrote her name the way it sounds.' },
    { id: 'add', scene: 'dictionary', say: 'So add it to your Dictionary, once.' },
    { id: 'next', scene: 'next', say: 'Next recording, Murmur knows the word.' },
    { id: 'guide', scene: 'next', say: 'Dictionary words guide new transcriptions.' },
    { id: 'cta', scene: 'end', say: 'Murmur is on the App Store. Link in bio.' },
  ],
};

// Voiced timing: per scene, the lines in order with the earliest offset (s from scene start) each may
// start, so visuals that the line describes have landed. `hook` means hookA or hookB by variant.
// A scene keeps its silent length unless the voice needs more (then it grows); `min` overrides that floor.
export const VO_PLACE = {
  r1: { hook: [['hook', 0.1]], upload: [['upload', 0.05], ['copies', 3.0]], rewind: [['local', 1.4], ['icloud', 2.8]], record: [['record', 0.1]], end: [['cta', 0.45]] },
  r2: { hook: [['hook', 0.1]], ticker: [['ticker', 0.1]], plans: [['plans', 0.1], ['prices', 1.6]], lifetime: { min: 4.2, lines: [['once', 0.1], ['free', 1.3]] }, end: [['cta', 0.45]] },
  r4: { hook: [['hook', 0.1]], tangle: [['before', 0.08]], transcript: [['after', 0.6]], summary: [['summary', 0.08], ['ai', 2.2]], end: [['cta', 0.45]] },
  r5: { hook: [['hook', 0.1]], wrong: [['wrong', 0.12]], dictionary: [['add', 0.12]], next: [['next', 0.15], ['guide', 1.9]], end: [['cta', 0.45]] },
};
export const VO_GAP = 0.25;   // silence between two lines in one scene
export const VO_TAIL = 0.4;   // hold after the last line of a scene
export const VO_END_TAIL = 0.7;

// Voiced cuts that move a visual beat: R5 shows the corrected note 0.8 s earlier (before "knows" is spoken),
// so its whoosh and check chime move with it. Other reels use CUES.
export const R5_VO_SHIFT = 0.8;
export const CUES_VO = {
  r5: CUES.r5.map(([t, k]) => [t === 12.2 || t === 13.0 ? t - R5_VO_SHIFT : t, k]),
};

// Scene boundaries in seconds (must sum to DURATION_S), see storyboards.md.
export const SCENES = {
  r1: [['hook', 0, 2], ['upload', 2, 8], ['rewind', 8, 14], ['record', 14, 17], ['end', 17, 20]],
  r2: [['hook', 0, 2], ['ticker', 2, 5.5], ['plans', 5.5, 11], ['lifetime', 11, 16], ['end', 16, 20]],
  r4: [['hook', 0, 2], ['tangle', 2, 4], ['transcript', 4, 10], ['summary', 10, 16.5], ['end', 16.5, 20]],
  r5: [['hook', 0, 2], ['wrong', 2, 5], ['dictionary', 5, 10.5], ['next', 10.5, 16.5], ['end', 16.5, 20]],
};
