# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2025-02-05)

**Core value:** Hear people when they talk to you without removing headphones or manually adjusting volume
**Current focus:** PROJECT COMPLETE

## Current Position

Phase: 3 of 3 (Speech Detection) - COMPLETE
Plan: 2 of 2 complete in Phase 3
Status: PROJECT COMPLETE
Last activity: 2026-02-05 - Completed 03-02-PLAN.md

Progress: [██████████] 100%

## Performance Metrics

**Velocity:**
- Total plans completed: 6
- Average duration: 3.2 min
- Total execution time: 20 min

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1 - App Shell | 2/2 | 5 min | 2.5 min |
| 2 - Volume Control | 2/2 | 6 min | 3 min |
| 3 - Speech Detection | 2/2 | 9 min | 4.5 min |

**Recent Trend:**
- Last 5 plans: 02-01 (2 min), 02-02 (4 min), 03-01 (4 min), 03-02 (5 min)
- Trend: Consistent

*Updated after each plan completion*

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
All decisions affecting this project:

- Swift Package Manager over Xcode project for simpler builds
- macOS 14+ target for @Observable support
- SettingsAccess library for reliable settings scene access
- 5% slider increments for duck level granularity
- Form with .formStyle(.grouped) for macOS settings appearance
- Task-based fade over Timer for Swift 6 concurrency safety
- 30 FPS animation rate for smooth volume transitions
- @MainActor isolation for audio controllers
- Single VolumeController instance shared via @State in App
- FluidAudio for VAD (Silero model, Neural Engine optimized)
- VAD threshold 0.5 as starting sensitivity
- Info.plist excluded from SwiftPM resources (limitation)
- Lifecycle management in MenuBarContentView via .task and .onChange
- cancelRestore() on speech start for continuous speech handling

### Pending Todos

None.

### Blockers/Concerns

- Info.plist LSUIElement requires Xcode project wrapper for proper app bundle in production (acceptable for development)

## Session Continuity

Last session: 2026-02-05
Stopped at: PROJECT COMPLETE - All phases delivered
Resume file: None

## Project Complete

All phases delivered:

### Phase 1: App Shell & Settings
1. [x] 01-01: App shell, menu bar integration, toggle
2. [x] 01-02: Settings panel with duck level slider

### Phase 2: Volume Control
1. [x] 02-01: VolumeController with fade algorithm
2. [x] 02-02: Test Duck Integration (user verified)

### Phase 3: Speech Detection
1. [x] 03-01: Speech Detection Foundation (FluidAudio, MicrophoneManager, SpeechDetector)
2. [x] 03-02: Complete Integration (wiring, UI, user verified)

## What Was Built

**Mute Bitch** - A macOS menu bar app that automatically ducks system volume when someone talks to you.

**Core features:**
- Menu bar presence with enable/disable toggle
- Smooth volume fade transitions (not jarring jumps)
- VAD-based speech detection (Silero model via FluidAudio)
- Automatic 3-second debounced restore after speech stops
- Configurable duck level (0-100%)
- Microphone permission handling with graceful denial UI

**Tech stack:**
- Swift 6 with strict concurrency
- SwiftUI with @Observable pattern
- SwiftPM for dependency management
- FluidAudio 0.12.0 for VAD
- ISSoundAdditions for system volume control
- SettingsAccess for settings window

**To run:**
```bash
cd MuteBitch
swift build
.build/debug/MuteBitch
```
