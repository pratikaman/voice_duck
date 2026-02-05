# Mute Bitch

## What This Is

A macOS menu bar app that automatically lowers system volume when someone in the room starts talking to you. Like the "awareness mode" on premium headphones (AirPods Pro, Sony WH-1000XM), but at the system level — works with any headphones or speakers.

## Core Value

Hear people when they talk to you without removing headphones or manually adjusting volume.

## Requirements

### Validated

(None yet — ship to validate)

### Active

- [ ] App runs in macOS menu bar
- [ ] Listens via Mac microphone for human speech
- [ ] Distinguishes room speech from own voice (near mic)
- [ ] Distinguishes room speech from music/song vocals
- [ ] Ducks system volume to configurable level when speech detected
- [ ] Restores volume 3 seconds after speech stops
- [ ] Quick toggle to enable/disable via menu bar
- [ ] Settings UI with slider for duck level (default ~20%)

### Out of Scope

- iOS/mobile version — macOS only for v1
- Per-app volume control — system volume only
- Voice command activation — purely automatic detection
- Recording/transcription — only detection, no capture

## Context

**Use case:** User wears headphones while working. Someone walks up to talk to them. The app detects this and ducks the audio so they can hear the conversation without removing headphones or fumbling for volume controls.

**Detection challenge:** Must distinguish between:
- Someone talking in the room (trigger) ✓
- User's own voice responding (ignore)
- Music with vocals playing (ignore)
- TV/background audio (ignore)

Approaches to explore:
- Voice distance/proximity detection
- Music vs speech classification
- Owner voice enrollment/recognition

## Constraints

- **Platform**: macOS only (uses system audio APIs and mic)
- **Privacy**: No audio recording or storage — detection only
- **Performance**: Must run efficiently as background process

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Menu bar app | Unobtrusive, always accessible, macOS standard | — Pending |
| 3 second restore delay | Prevents volume bouncing during conversation pauses | — Pending |
| System-wide volume | Simpler than per-app, works universally | — Pending |

---
*Last updated: 2025-02-05 after initialization*
