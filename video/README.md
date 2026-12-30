# Sillita launch video

A 35-second, 1920×1080, 60 fps launch film built with [HyperFrames](https://hyperframes.heygen.com) (HTML rendered to video).

Requires Node.js 22+ and FFmpeg (`brew install ffmpeg`). Run everything from this folder; there is nothing to install.

```bash
npm run dev      # live preview in HyperFrames Studio
npm run check    # lint, layout, contrast and timing checks
npm run render   # writes out/sillita-launch-16x9.mp4
npm run score    # rebuilds the soundtrack (only after editing scripts/score.mjs)
```

For a quick draft: `npx --yes hyperframes@0.10.82 render . --quality draft --output out/draft.mp4`

## Files

| File | Time | What it shows |
| --- | --- | --- |
| `index.html` | 0–35 s | Assembles the scenes and the soundtrack |
| `compositions/mess.html` | 0–8 s | One screenshot becomes a landslide of files |
| `compositions/bedroom.html` | 8–14.5 s | The bedroom chair everyone has, filling up with clothes |
| `compositions/sillita.html` | 14.5–26 s | The chair lands on the desktop, swallows the mess and tidies it |
| `compositions/skins.html` | 26–31 s | Wood, Pixel and Clay, then the slot machine |
| `compositions/outro.html` | 31–35 s | "A place to organize your mess." and the GitHub link |
| `assets/mess.js` | – | Shared pieces: file icons, the pile, loose clothes, wallpaper |
| `scripts/score.mjs` | – | Original soundtrack, generated in code (120 BPM) |

The soundtrack is timed to the picture. If you move a moment in a scene, move its sound in `scripts/score.mjs` too, then run `npm run score`.

`assets/chair_pixel_medium.png` differs from the app's copy: its baked-in ground shadow is removed so it works on dark backgrounds.

`out/` is ignored by git, so rendered videos stay on your disk only.
