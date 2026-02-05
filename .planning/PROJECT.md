# Mute Bitch

## What This Is

A macOS menu bar app that automatically lowers system volume when someone in the room starts talking to you. Like the "awareness mode" on premium headphones (AirPods Pro, Sony WH-1000XM), but at the system level — works with any headphones or speakers.

## Core Value

Hear people when they talk to you without removing headphones or manually adjusting volume.

## Current State

**Shipped:** v1.0 MVP (2026-02-05)

**Tech stack:** Swift 6, SwiftUI, FluidAudio 0.12.0, ISSoundAdditions 2.0.1, SettingsAccess 2.1.0

**Codebase:** 737 lines Swift across 10 files

**To run:**
```bash
cd MuteBitch
swift build
.build/debug/MuteBitch
```

## Requirements

### Validated

- ✓ App runs in macOS menu bar — v1.0
- ✓ Listens via Mac microphone for human speech — v1.0
- ✓ Ducks system volume to configurable level when speech detected — v1.0
- ✓ Restores volume 3 seconds after speech stops — v1.0
- ✓ Quick toggle to enable/disable via menu bar — v1.0
- ✓ Settings UI with slider for duck level (default ~20%) — v1.0

### Active

- [ ] Distinguishes room speech from own voice (near mic) — DET-03
- [ ] Distinguishes room speech from music/song vocals — DET-04
- [ ] Icon provides visual feedback when speech detected — UI-04
- [ ] App remembers volume state and recovers after crash — VOL-04
- [ ] App can launch at login — SYS-01
- [ ] App optimized for low CPU/battery impact — SYS-02
- [ ] App handles sleep/wake gracefully — SYS-03
- [ ] App handles audio device changes — SYS-04

### Out of Scope

- iOS/mobile version — macOS only
- Per-app volume control — system volume only
- Voice command activation — purely automatic detection
- Recording/transcription — only detection, no capture

## Context

**Use case:** User wears headphones while working. Someone walks up to talk to them. The app detects this and ducks the audio so they can hear the conversation without removing headphones or fumbling for volume controls.

**Detection challenge:** Must distinguish between:
- Someone talking in the room (trigger) ✓ Implemented
- User's own voice responding (ignore) — v2 candidate
- Music with vocals playing (ignore) — v2 candidate
- TV/background audio (ignore) — partially handled by VAD

## Constraints

- **Platform**: macOS only (uses system audio APIs and mic)
- **Privacy**: No audio recording or storage — detection only
- **Performance**: Must run efficiently as background process

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Menu bar app | Unobtrusive, always accessible, macOS standard | ✓ Good |
| 3 second restore delay | Prevents volume bouncing during conversation pauses | ✓ Good |
| System-wide volume | Simpler than per-app, works universally | ✓ Good |
| SwiftPM over Xcode | Simpler builds, faster iteration | ✓ Good |
| FluidAudio VAD | Silero model, Neural Engine optimized, streaming API | ✓ Good |
| @MainActor isolation | Swift 6 concurrency safety | ✓ Good |
| AudioCaptureHelper pattern | Isolate AVAudioEngine from MainActor for Swift 6 | ✓ Good |
| 30 FPS fade animation | Smooth visual/audible transitions | ✓ Good |
| cancelRestore on speech start | Handles natural pauses in conversation | ✓ Good |

---
*Last updated: 2026-02-05 after v1.0 milestone*
