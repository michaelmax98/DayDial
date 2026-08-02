# DayDial — development notes

macOS menu bar app (SwiftUI, macOS 13+, SwiftPM) showing the day burning down
as a ring. Sibling of BetterBattery — shares its machinery and conventions.

## Conventions that must hold

- **Update controls stay at the very bottom of the panel** (with Quit) —
  explicit user preference carried over from BetterBattery.
- **Menu bar glyph must be rendered offscreen via ImageRenderer** to an
  NSImage — the status item pipeline mangles live layered SwiftUI views.
- **Efficiency is a feature** (explicit user requirement): the glyph
  re-renders only when its `cacheKey` changes (ring angle quantized to
  1/300th), and the 1 Hz Ticker pauses while displays sleep. Don't add
  timers, disk writes, or per-tick allocations casually.
- **Never change `CFBundleIdentifier`** (`com.daydial.app`): settings are
  keyed to it.
- The in-place updater never hardcodes the bundle name — it installs whatever
  `.app` the release DMG contains.
- Releases ship via `release.yml` **workflow_dispatch** with a `version`
  input (tag created server-side); each release uploads
  `DayDial-<version>.dmg` plus stable-named `DayDial.dmg`. CI green first.
- Sunrise/sunset is a NOAA-style formula from user-entered lat/lon — no
  CoreLocation, no permission prompts.
- The app source is mirrored into `michaelmax98/ClaudeCode`
  (branch `claude/macos-battery-widget-gl5ba3`, folder `DayDial/`).
