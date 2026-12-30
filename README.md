# 🪑 Sillita

**The spot for everything you don't know where to put yet.**

Sillita is a free, open-source macOS app (macOS 14 Sonoma or later) inspired by *the bedroom chair* where clothes pile up until it's time to tidy up. It places a floating chair on your desktop that visually piles up with cozy clothes as you collect screenshots, photos, videos, documents, and folders — and whenever you're ready, click it to browse, preview, or organize everything in seconds.

---

## ✨ Features

- **Repositionable desktop chair**: Drag the chair anywhere on your screen (or across monitors). Position, size, and window level (*On desktop* or *Always on top*) are saved automatically.
- **3 visual skins with 4 stages each**: Switch anytime in Settings between **Wood**, **Pixel**, and **Clay** — each visually fills up with clothes as files accumulate (`0`, `1–5`, `6–19`, `20+`) alongside a subtle counter badge.
- **Two capture modes**:
  - **Manual**: Drag and drop files or folders from Finder, Desktop, or your browser directly onto the chair, or click **Collect Desktop** whenever you want to sweep your desktop clean.
  - **Automatic**: New files landing on `~/Desktop` are moved to the chair automatically (with smart debouncing so in-progress downloads and screenshots aren't interrupted).
- **Built-in file explorer**:
  - Instant search, category filter chips, and sorting.
  - **Select all & bulk actions**: Select all visible files (or pick individual items) to preview, reveal in Finder, return to Desktop, or move to Trash in one click.
  - **Native Quick Look**: Press `Space` or click the preview icon to inspect files natively.
  - Drag files right back out of Sillita into Finder, Mail, Slack, or any other app.
- **One-click Tidy up (Organize)**:
  - **100% local & offline**: Automatically groups items into clean folders (`Screenshots`, `Images`, `Documents`, `Videos`, `Audio`, `Folders`, `Archives`, `Code`, `Other`) with checkboxes, editable folder names, live preview, and **Undo**.
  - **Optional Claude integration**: Connect your local **Claude CLI** or an **Anthropic API Key** (stored securely in the macOS Keychain) for complex, instruction-driven organization (by project, client, work vs. personal, etc.). Only filenames and metadata are sent — **file contents never leave your Mac**.
- **Native macOS polish**: Follows your macOS **Light / Dark** appearance and **English / Spanish** system language automatically (defaulting to English for other locales), with live overrides in Settings.
- **No App Store, no accounts, no telemetry**: Your files stay locally on your Mac in `~/Library/Application Support/Sillita/Chair`.

---

## 📦 Download & Install

### From GitHub Releases (DMG)
1. Download the latest `Sillita-<version>.dmg` from **Releases**.
2. Open the `.dmg` and drag **Sillita.app** into **Applications**.
3. Because Sillita is open-source and distributed outside the App Store, macOS Gatekeeper may ask for confirmation on first launch: **Right-click → Open** on `Sillita.app` (or allow it in *System Settings → Privacy & Security*).

### Build from Source

Requires **macOS 14.0+** and **Xcode 16+ / Swift 6.0+**.

```bash
git clone https://github.com/cesaralvrz/sillita.git
cd sillita

# Run unit tests
swift test

# Run in development mode
swift run SillitaApp

# Build Sillita.app in dist/Sillita.app
./scripts/build-app.sh

# Package installer in dist/Sillita-0.1.0.dmg
./scripts/package-dmg.sh
```

---

## 🏗️ Architecture

Structured as a clean Swift 6 package with three modules:

- `Sources/SillitaCore`: Models (`ChairStage`, `ChairSkin`, `FileCategory`, `SillitaItem`, `SillitaSettings`, `AppLanguage`, `OrganizationPlan`), persistent file storage (`ChairStorageManager`), debounced desktop watcher (`DesktopWatcher`), and offline rule-based organizer (`LocalOrganizer`).
- `Sources/SillitaAI`: Optional Claude integration (`ClaudeOrganizer` supporting both local Claude CLI and Anthropic Messages API, `KeychainStore`, metadata-only `ClaudePromptBuilder`, and `ClaudeResponseParser`).
- `Sources/SillitaApp`: Native macOS SwiftUI + AppKit interface (`ChairPanelController`, `MenuBarController`, warm adaptive Light/Dark theme, Quick Look coordinator, and views).
- `Tests/`: Swift Testing unit test suite (`SillitaCoreTests` and `SillitaAITests`).

---

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for details.
