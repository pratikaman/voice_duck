# Phase 1: App Shell & Settings - Context

**Gathered:** 2025-02-05
**Status:** Ready for planning

<domain>
## Phase Boundary

Menu bar app with toggle, settings panel, and duck level configuration. User can enable/disable detection and set the volume level to duck to.

</domain>

<decisions>
## Implementation Decisions

### Claude's Discretion

User opted for YOLO mode — Claude has full discretion on implementation details. Following macOS conventions and research recommendations:

**Menu bar icon:**
- SF Symbol based (waveform or speaker variant)
- Two states: enabled (filled) and disabled (outline/dimmed)
- Left-click opens menu with toggle + settings access

**Toggle interaction:**
- Toggle in menu dropdown (standard macOS pattern)
- Visual state change on icon confirms action
- No keyboard shortcut in v1 (deferred to v2)

**Settings panel:**
- SwiftUI Settings scene (MenuBarExtra .window style)
- Opens from "Settings..." menu item
- Minimal UI: duck level slider + enabled state

**Duck level slider:**
- Range: 0-100% with 5% increments
- Default: 20%
- Live preview not needed (user sets once)
- Persists via UserDefaults

</decisions>

<specifics>
## Specific Ideas

No specific requirements — open to standard macOS approaches. Research recommends SwiftUI MenuBarExtra with .window style for settings.

</specifics>

<deferred>
## Deferred Ideas

- Keyboard shortcut for toggle — v2
- Visual feedback when speech detected — v2
- Launch at login option — v2

</deferred>

---

*Phase: 01-app-shell-settings*
*Context gathered: 2025-02-05*
