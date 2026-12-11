<p align="center">
  <img src="assets/icon.png" width="96" height="96" alt="HolyMole icon" />
</p>

<h1 align="center">HolyMole</h1>

<p align="center">
  Open-source minimal dark macOS cleaner &amp; system health app.<br/>
  Inspect every cache before deleting — powered by <a href="https://github.com/tw93/Mole">Mole</a> (<code>mo</code>).
</p>

---

## Features

- **Smart Clean (`mo clean --dry-run` → inspect → `mo clean`)** — expandable category breakdown with search filter so you see every cache, log, and temp item and its size before confirming cleanup.
- **Disk Map (`mo analyze --json`)** — drill down into your largest directories (`~`, `~/Library`, `/Applications`, `~/Downloads`) and reveal items in Finder.
- **System Health (`mo status --json`)** — live health score, disk, memory/swap/pressure, CPU, battery cycles, and power telemetry.
- **Tools (`mo optimize`, `mo purge`, `mo installer`)** — run dry-run previews with full line-by-line output before cleaning build artifacts, stale installers, or refreshing caches.
- **History (`mo history --json`)** — view past cleanup sessions and reclaimed space.
- **Native macOS design** — dark obsidian window with Paper Mono typography, optional menu bar quick-open icon, and Launch at Login (`SMAppService`).

## Credits

HolyMole is an open-source native SwiftUI frontend built on top of [**Mole**](https://github.com/tw93/Mole) by [@tw93](https://github.com/tw93). All cleanup engines, safety whitelists, disk analysis, and system telemetry are provided by the `mo` CLI.

## Requirements

- macOS 14+ (Sonoma or newer)
- [Mole](https://github.com/tw93/Mole) installed via Homebrew:
  ```bash
  brew install mole
  ```
- Swift 6 toolchain (`xcode-select --install`)
- Optional: Paper Mono font (falls back to system monospace)

## Build & Install

```bash
./scripts/build-app.sh
open /Applications/HolyMole.app
```

## License

MIT
