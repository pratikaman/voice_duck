# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2025-02-05)

**Core value:** Hear people when they talk to you without removing headphones or manually adjusting volume
**Current focus:** Phase 3 - Speech Detection (in progress)

## Current Position

Phase: 3 of 3 (Speech Detection)
Plan: 1 of 2 complete in Phase 3
Status: In progress
Last activity: 2026-02-05 - Completed 03-01-PLAN.md

Progress: [████████░░] 83%

## Performance Metrics

**Velocity:**
- Total plans completed: 5
- Average duration: 2.8 min
- Total execution time: 15 min

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1 - App Shell | 2/2 | 5 min | 2.5 min |
| 2 - Volume Control | 2/2 | 6 min | 3 min |
| 3 - Speech Detection | 1/2 | 4 min | 4 min |

**Recent Trend:**
- Last 5 plans: 01-02 (3 min), 02-01 (2 min), 02-02 (4 min), 03-01 (4 min)
- Trend: Consistent

*Updated after each plan completion*

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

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

### Pending Todos

None.

### Blockers/Concerns

- Info.plist LSUIElement requires Xcode project wrapper for proper app bundle in production (acceptable for development)

## Session Continuity

Last session: 2026-02-05
Stopped at: Completed 03-01-PLAN.md - Speech Detection Foundation
Resume file: None

## Phase 2 Complete

All plans complete:
1. [x] 02-01: VolumeController with fade algorithm
2. [x] 02-02: Test Duck Integration (user verified)

VolumeController API ready for Phase 3:
- duck(to: Float) - fade to target volume
- scheduleRestore() - debounced 3s restore
- cancelRestore() - cancel pending restore
- currentVolume, isDucked - observable state
- Test Duck button verified smooth fade behavior

## Phase 3 In Progress

Plan 03-01 complete:
1. [x] 03-01: Speech Detection Foundation
   - FluidAudio 0.12.0 dependency added
   - MicrophoneManager for permission + audio capture
   - SpeechDetector with VAD integration
   - NSMicrophoneUsageDescription in Info.plist

Next: 03-02 - Wire SpeechDetector to VolumeController

SpeechDetector API ready for wiring:
- requestPermission() - async permission request
- start() - begin speech detection
- stop() - stop detection
- isSpeechDetected - observable state
- permissionStatus - microphone permission state
