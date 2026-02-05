# Project Milestones: Mute Bitch

## v1.0 MVP (Shipped: 2026-02-05)

**Delivered:** A macOS menu bar app that automatically ducks system volume when someone talks to you using VAD speech detection.

**Phases completed:** 1-3 (6 plans total)

**Key accomplishments:**

- Menu bar app with enable/disable toggle and settings panel (SwiftUI MenuBarExtra)
- VolumeController with smooth 30 FPS exponential fade transitions
- 3-second debounced volume restore after speech stops
- FluidAudio VAD integration with Silero speech detection model
- Microphone permission handling with graceful denial UI
- Complete speech→duck→restore loop verified end-to-end

**Stats:**

- 10 files created/modified
- 737 lines of Swift
- 3 phases, 6 plans
- 1 day from start to ship

**Git range:** `feat(01-01)` → `feat(03-02)`

**Tech stack:** Swift 6, SwiftUI, FluidAudio 0.12.0, ISSoundAdditions 2.0.1, SettingsAccess 2.1.0

**What's next:** v1.1 could address self-voice filtering (DET-03), music vocal filtering (DET-04), or system polish (launch at login, low CPU optimization).

---
