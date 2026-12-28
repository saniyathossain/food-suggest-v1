# Pathya, the one-minute film

The app and the website together in one film. Two sizes, 60 seconds at 60 frames a second, with an English voice and subtitles:

- `PathyaWide`: 1920 × 1080, for YouTube and the website
- `PathyaTall`: 1080 × 1920, for Reels, Shorts and TikTok

| What | Where |
| --- | --- |
| The words that are spoken and shown | `script.json` |
| The spoken lines | `voice/*.wav`, made with Kokoro-82M (Apache 2.0), voice `af_heart` |
| When each line is spoken | `src/timeline.json`, written by `tools/timing.mjs` |
| Voice, music and taps in one file | `public/sound/film.wav`, written by `tools/sound.mjs` |
| The finished films and their subtitles | `../videos/` |
| The scenes | `src/Film.tsx`, `src/pieces.tsx` |
| What the phone and the website show, and when | `src/Phone.tsx`, `src/Browser.tsx`, drawn by `src/Views.tsx` |
| Pictures of the app | `public/screens/`, 1170 px wide |
| Pictures of the website | `public/web/`: `w-*` from a window 1120 px wide for the wide film, `n-*` from one 820 px wide for the tall film |

The music is worked out note by note in `tools/sound.mjs`. The food pictures are from Pixabay, the fonts are under the SIL Open Font
License, the icons are Hugeicons (MIT). The screens are the real iPhone app and
the real website, with the sample member Rahima Akter. Both show the same feature at the same time; `STANDS` in `src/Film.tsx` says where
each of them stands, and they change sides so that no part of a page stays hidden.

## Change a word

1. Change it in `script.json`, and say the line again with `tools/speak.mjs` (needs `kokoro-js` and its model).
2. `node tools/timing.mjs voice`, then `node tools/sound.mjs`.
3. `npx remotion studio` to look, then:

```bash
npx remotion render PathyaWide ../videos/pathya-intro-1920x1080.mp4 --codec=h264 --crf=16 --color-space=bt709
npx remotion render PathyaTall ../videos/pathya-intro-1080x1920.mp4 --codec=h264 --crf=16 --color-space=bt709
```

Remotion is free for one person and for companies of up to three people. A bigger company needs a licence: https://remotion.dev/license
