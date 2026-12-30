# Sillita landing page

Static HTML, CSS and JavaScript. There is no build step and nothing to install, and every asset is in this folder.

## Preview

Open `index.html` in a browser, or serve the folder:

```bash
python3 -m http.server 4173 --directory web
```

## Deploy

**Vercel**: import the repository, set **Root Directory** to `web`, choose the **Other** framework preset and leave the build command empty. From a terminal: `cd web && npx vercel --prod`.

**Cloudflare Pages**: connect the repository, leave the build command empty and set the output directory to `web`. From a terminal: `npx wrangler pages deploy web`.

**GitHub Pages**: Pages can only publish the root or `/docs` of a branch, so push this folder to its own branch, then select `gh-pages` and `/ (root)` in **Settings → Pages**:

```bash
git subtree push --prefix web origin gh-pages
```

All paths are relative, so the page also works under a subpath such as `/sillita/`.

## Edit

- **Copy**: English is in `index.html`. Spanish is in the `SPANISH` table in `app.js`, matched by `data-i18n` key. Text that changes while you use the demo is in `DYNAMIC`, in both languages.
- **Colors**: tokens at the top of `styles.css`, taken from `SillitaTheme.swift`. The dark palette appears twice, once for the system setting and once for the toggle.
- **Chairs**: `assets/chairs/<skin>-<stage>.webp`, full-size 1024 px WebP versions of the PNGs in `Sources/SillitaApp/Resources`. To update one:

  ```bash
  cwebp -q 88 -alpha_q 100 -m 6 Sources/SillitaApp/Resources/chair_clay_light.png -o web/assets/chairs/clay-light.webp
  ```

- **Social preview**: once the site has a domain, add an `og:image` tag with an absolute URL.

The display font is [Fredoka](https://github.com/hafontia/Fredoka-One), under the SIL Open Font License (`assets/fonts/OFL.txt`).
