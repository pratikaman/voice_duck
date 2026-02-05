# Roadmap: Mute Bitch

## Overview

Mute Bitch delivers automatic volume ducking when someone talks to you in 3 phases: first establishing the menu bar app shell with settings, then implementing smooth volume control with transitions and restoration logic, and finally integrating speech detection via VAD to wire it all together. Each phase delivers testable value, with Phase 2 enabling manual trigger testing before detection exists.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: App Shell & Settings** - Menu bar app with toggle, settings panel, and duck level configuration
- [x] **Phase 2: Volume Control** - Smooth fade transitions and automatic restoration after speech stops
- [x] **Phase 3: Speech Detection** - VAD integration with microphone permissions, wired to volume ducking

## Phase Details

### Phase 1: App Shell & Settings
**Goal**: User has a functional menu bar app they can toggle and configure
**Depends on**: Nothing (first phase)
**Requirements**: UI-01, UI-02, UI-03, VOL-01
**Success Criteria** (what must be TRUE):
  1. App icon appears in macOS menu bar showing enabled/disabled state
  2. User can click menu bar icon to toggle detection on/off
  3. User can open settings panel from menu bar
  4. User can adjust duck level via slider (slider saves preference)
**Plans**: 2 plans

Plans:
- [x] 01-01-PLAN.md — App shell, menu bar integration, toggle, and state management
- [x] 01-02-PLAN.md — Settings panel with duck level slider

### Phase 2: Volume Control
**Goal**: App can duck system volume smoothly and restore it reliably
**Depends on**: Phase 1
**Requirements**: VOL-02, VOL-03
**Success Criteria** (what must be TRUE):
  1. Volume changes use smooth fade transitions (not abrupt jumps)
  2. Volume automatically restores 3 seconds after trigger stops
  3. Manual "test duck" button demonstrates the fade behavior
**Plans**: 2 plans

Plans:
- [x] 02-01-PLAN.md — VolumeController with ISSoundAdditions and fade transitions
- [x] 02-02-PLAN.md — Wire controller to app, add Test Duck button with verification

### Phase 3: Speech Detection
**Goal**: App automatically detects speech and triggers volume ducking
**Depends on**: Phase 2
**Requirements**: DET-01, DET-02
**Success Criteria** (what must be TRUE):
  1. App requests microphone permission on first launch
  2. App handles microphone permission denial gracefully (shows status, doesn't crash)
  3. App detects human speech via microphone using VAD
  4. Speech detection triggers volume ducking automatically
  5. Full loop works: speech detected -> volume ducks -> speech stops -> volume restores
**Plans**: 2 plans

Plans:
- [x] 03-01-PLAN.md — FluidAudio dependency, MicrophoneManager, and SpeechDetector foundation
- [x] 03-02-PLAN.md — Wire SpeechDetector to VolumeController, UI updates, human verification

## Progress

**Execution Order:**
Phases execute in numeric order: 1 -> 2 -> 3

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. App Shell & Settings | 2/2 | Complete | 2025-02-05 |
| 2. Volume Control | 2/2 | Complete | 2026-02-05 |
| 3. Speech Detection | 2/2 | Complete | 2026-02-05 |
