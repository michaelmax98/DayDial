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

- **Live values must ease, not snap.** This is what separates "smooth" from
  "laggy" across this app family. The Ticker publishes at 1 Hz, so any readout
  bound straight to it teleports between discrete states. The hero ring and
  time-left already ease; the progress tiles did not, and stuttering right
  beside a smooth ring was more obvious than either alone. Give numbers
  `.contentTransition(.numericText())` and give bars/rings an
  `.animation(.easeOut(…), value:)`, keyed on the **quantised**
  `Int(fraction * 1000)` the hero uses so the whole panel moves as one.

- **Never animate with `TimelineView`.** Its schedule needs SwiftUI to
  re-evaluate the view every frame, and it does **not** tick inside a
  `MenuBarExtra(.window)` panel — the view then only redraws on the 1 Hz
  publish, so anything time-based lurches a whole second at a time. (It
  shipped that way in BetterBattery's fan icon.) Use a render-server
  animation instead: `repeatForever` or `.animation(value:)`, handed to the
  compositor once, no per-frame SwiftUI work, no new timer.

- **Panel-only animation is free at idle.** The panel is unrendered while the
  menu bar item is closed, so easing costs nothing until someone opens it.
  That is the only reason it's allowed: never move a continuous animation into
  the glyph path, and never drive one with a repeating `Timer`.

- **Keep per-tick work out of view bodies.** A panel body re-evaluates on
  every 1 Hz publish, so anything expensive there runs once a second for as
  long as the panel is open. Derive it in the model instead.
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
