<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/media/title-dark.png" />
  <img src="docs/media/title-light.png" alt="Sillita. The spot for everything you don't know where to put yet." width="700" />
</picture>

<br />
<br />

<img src="docs/media/hero-desktop.png" alt="A Mac desktop with files flying onto a wooden chair piled with clothes. A badge shows 12 files on the chair." width="100%" />

<br />
<br />

### [Try it in your browser at sillita.app ›](https://sillita.app)

Free and open source. For macOS 14 and later.<br />
[Download ›](https://github.com/cesaralvrz/sillita/releases/latest/download/Sillita.dmg) &nbsp;·&nbsp; [Build from source ›](#build-from-source)

</div>

---

## Out of sight. Until you're ready.

Drag any screenshot, PDF, video, or folder onto the chair — or turn on automatic mode so everything that lands on your Desktop moves there on its own. As files accumulate, the clothes pile up (`0` · `1–5` · `6–19` · `20+`) so you can *feel* when it's time to tidy up.

<div align="center">
<img src="docs/media/pile-up.gif" alt="Files flying into Sillita and piling up" width="760" />
</div>

---

## One click to tidy up.

Click the chair to browse, search, Quick Look (`Space`), select all for bulk actions, or hit **Tidy up ✨**. Sillita groups everything locally into clean folders (`Screenshots`, `Documents`, `Videos`, `Other`, …) with full preview and **Undo**.

<div align="center">
<img src="docs/media/tidy-up.gif" alt="One click Tidy up in Sillita" width="760" />
</div>

---

## Works offline. Optional Claude.

Sillita works **100% locally with zero API keys**. If you want smarter, instruction-driven sorting (*"separate client work from personal"*), connect your local **Claude CLI** or an **Anthropic API Key** (stored in the macOS Keychain). Only filenames and metadata are sent — file contents never leave your Mac.

---

## Make it yours.

Switch skins anytime between **Wood**, **Pixel**, and **Clay**. Sillita adapts automatically to macOS **Light & Dark** appearance and **English / Spanish** system language (defaulting to English), with live overrides in Settings.

<div align="center">
<img src="docs/media/skins-showcase.png" alt="Wood, Pixel, and Clay skins" width="760" />
</div>

---

## Download

1. Download the latest `Sillita-<version>.dmg` from [Releases](https://github.com/cesaralvrz/sillita/releases/latest).
2. Open the `.dmg` and drag **Sillita.app** into **Applications**.
3. On first launch (outside the App Store), **Right-click → Open** on `Sillita.app` to allow it past Gatekeeper.

## Build from source

Requires **macOS 14.0+** and **Xcode 16+ / Swift 6.0+**.

```bash
git clone https://github.com/cesaralvrz/sillita.git
cd sillita

swift test                 # run all 91 unit tests
swift run SillitaApp       # run in development
./scripts/build-app.sh     # build dist/Sillita.app
./scripts/package-dmg.sh   # package dist/Sillita-0.1.0.dmg
```

<details>
<summary>Project structure</summary>

- `Sources/SillitaCore` — Models (`ChairStage`, `ChairSkin`, `SillitaItem`, `SillitaSettings`), persistent storage, debounced `DesktopWatcher`, and offline `LocalOrganizer`.
- `Sources/SillitaAI` — Optional `ClaudeOrganizer` (local Claude CLI + Anthropic Messages API, Keychain storage, metadata-only prompts).
- `Sources/SillitaApp` — Native macOS SwiftUI + AppKit app, floating desktop chair, Menu Bar extra, Quick Look, Light/Dark theme.
- `web/` — Static landing page with interactive desktop chair demo.
- `video/` — Hyperframes 16:9 launch video project.

</details>

---

<div align="center">
MIT License · Made for messy macOS desktops.
</div>
