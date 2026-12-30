# Sillita launch video

A 28-second, 1920×1080, 60 fps launch film built with [HyperFrames](https://hyperframes.heygen.com) (HTML rendered to video).

Requires Node.js 22+ and FFmpeg (`brew install ffmpeg`). Run everything from this folder; there is nothing to install.

```bash
npm run dev      # live preview in HyperFrames Studio
npm run check    # lint, layout, contrast and timing checks
npm run render   # writes out/sillita-launch-16x9.mp4
```

For a quick draft: `npx --yes hyperframes@0.10.82 render . --quality draft --output out/draft.mp4`

## Files

| File | Time | What it shows |
| --- | --- | --- |
| `index.html` | 0–28 s | Assembles the scenes and sound effects |
| `compositions/desktop.html` | 0–17.9 s | Messy desktop, chair filling up, Tidy up window |
| `compositions/skins.html` | 17.9–23.6 s | Wood, Pixel and Clay skins, light-to-dark wipe |
| `compositions/outro.html` | 23.6–28 s | Icon, tagline and GitHub link |

If you change a scene's length, update `data-start` / `data-duration` in `index.html`, including the sound effects after it.

`assets/chair_pixel_medium.png` differs from the app's copy: its baked-in ground shadow is removed so it works on dark backgrounds.

`out/` is ignored by git, so rendered videos stay on your disk only.
