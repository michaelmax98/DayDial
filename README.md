# DayDial

**A macOS menu bar dial that shows your day burning down — so "how much day is left?" is answered the way your battery icon answers "how much charge?"**

<p align="center">
  <a href="https://github.com/michaelmax98/DayDial/releases/latest/download/DayDial.dmg">
    <img src="docs/download-button.svg" width="232" alt="Download for macOS (DMG)">
  </a>
  <br>
  <sub>Direct download · macOS 13+ · free &amp; open source · <a href="https://github.com/michaelmax98/DayDial/releases/latest">all releases</a> · <a href="https://buymeacoffee.com/michaelmaxwell">☕ buy me a coffee</a></sub>
</p>

[![Latest release](https://img.shields.io/github/v/release/michaelmax98/DayDial?label=latest&color=2ea44f)](https://github.com/michaelmax98/DayDial/releases/latest)
[![CI](https://github.com/michaelmax98/DayDial/actions/workflows/ci.yml/badge.svg)](https://github.com/michaelmax98/DayDial/actions/workflows/ci.yml)

A small ring sits in your menu bar, full in the morning and draining as the day goes — green with plenty of day ahead, amber as it runs low, red at the wire. Click it for the full dial, time remaining, and your year/week progress.

## Install

1. Click the **Download** button above (it always grabs the newest DMG)
2. Open it and drag **DayDial** into **Applications**
3. Launch it — the dial appears in your menu bar

> **First launch on a fresh download:** releases aren't notarized with a paid Apple Developer ID, so macOS may block the first open. Go to **System Settings → Privacy & Security**, scroll to the "DayDial was blocked" notice, and click **Open Anyway** (older macOS: right-click the app → **Open**). Only needed once.

Requires macOS 13 Ventura or later. No permissions, no network use except update checks.

## Features

- **Your day, defined your way** — the dial can track your **waking day** (custom hours, default 7:00–23:00), your **workday** (default 9:00–17:00), actual **daylight** (sunrise to sunset computed from a latitude/longitude you enter — no location permission needed), or the literal **24 hours**.
- **Menu bar readings** — ring only, time left (like `5:20`), or percent left, drawn flat and crisp in the same style as its sibling app [BetterBattery](https://github.com/michaelmax98/BetterBattery).
- **The existential dashboard** — the panel shows time remaining as the hero number plus Year, Week, and Day-of-year progress tiles, quietly ticking along.
- **In-app updates** — checks this repo's Releases page; one press downloads, verifies the published sha256, swaps the app in place, and relaunches.
- Native SwiftUI, light/dark aware, no Dock icon, optional Launch at Login.

## Build from source

```bash
git clone https://github.com/michaelmax98/DayDial.git
cd DayDial
swift run -c release      # run it directly
./build-app.sh            # or build build/DayDial.app
```

Releases are built by GitHub Actions: the release workflow compiles on a macOS runner, packages the DMG, and publishes it with a stable-named `DayDial.dmg` so the download button always serves the newest version.

## Support

Free and open source. If it earns a spot in your menu bar, you can [buy me a coffee](https://buymeacoffee.com/michaelmaxwell) ☕

## License

[MIT](LICENSE)
