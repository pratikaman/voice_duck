import Foundation
import ISSoundAdditions

/// Controls system volume with smooth fade transitions for natural-sounding volume ducking.
///
/// Uses exponential ease-out curve for fades that sound natural to human ears.
/// Task-based animation at 30 FPS provides smooth visual and audible transitions.
@MainActor
@Observable
final class VolumeController {

    // MARK: - Public State (Read-Only)

    /// Current system volume (0.0-1.0) - updated during fades for UI display
    private(set) var currentVolume: Float = 1.0

    /// Whether the volume is currently ducked
    private(set) var isDucked: Bool = false

    // MARK: - Private State

    /// Volume level saved before ducking, restored when speech stops
    private var originalVolume: Float = 1.0

    /// Task driving smooth fade animation
    private var fadeTask: Task<Void, Never>?

    /// Task for delayed volume restore (debounced)
    private var restoreTask: Task<Void, Never>?

    // MARK: - Configuration Constants

    /// Fade animation updates per second (30 FPS for smooth animation)
    private let fadeUpdatesPerSecond: Double = 30

    /// Duration of volume fade in seconds
    private let fadeDuration: TimeInterval = 0.3

    /// Delay before restoring volume after speech stops (debounce period)
    /// Set to 4 seconds to handle natural pauses in longer conversations
    private let restoreDelay: TimeInterval = 4.0

    // MARK: - Initialization

    init() {
        // Initialize current volume from system
        currentVolume = Sound.output.volume
    }

    // MARK: - Public Methods

    /// Duck the volume to a target level.
    ///
    /// Cancels any pending restore and smoothly fades to the target volume.
    /// If not already ducked, saves the current volume for later restoration.
    ///
    /// - Parameter targetVolume: The volume level to duck to (0.0-1.0)
    func duck(to targetVolume: Float) {
        // Cancel any pending restore - speech is active
        restoreTask?.cancel()
        restoreTask = nil

        // Save original volume only if not already ducked
        if !isDucked {
            originalVolume = Sound.output.volume
            startFade(to: targetVolume)
            isDucked = true
        }
    }

    /// Schedule volume restoration after speech stops.
    ///
    /// Uses debouncing: if called again before restore completes, the timer resets.
    /// This handles brief pauses in speech without volume yo-yo effects.
    func scheduleRestore() {
        // Cancel existing restore task (this is the debounce)
        restoreTask?.cancel()

        // Capture restore delay and original volume before creating task
        let delay = restoreDelay
        let targetVolume = originalVolume

        // Create new restore task with delay
        restoreTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(for: .seconds(delay))

                guard !Task.isCancelled, let self else { return }

                // Restore to original volume
                self.startFade(to: targetVolume)
                self.isDucked = false
            } catch {
                // Task was cancelled - speech resumed, no restore needed
            }
        }
    }

    /// Cancel any pending volume restoration.
    ///
    /// Called when speech is detected again while waiting to restore.
    func cancelRestore() {
        restoreTask?.cancel()
        restoreTask = nil
    }

    // MARK: - Private Methods

    /// Start a smooth fade to the target volume using exponential ease-out.
    ///
    /// - Parameter targetVolume: The volume to fade to (0.0-1.0)
    private func startFade(to targetVolume: Float) {
        // Cancel any existing fade
        fadeTask?.cancel()
        fadeTask = nil

        // Capture starting state
        let startVolume = Sound.output.volume
        let volumeDelta = targetVolume - startVolume

        // Skip fade if change is negligible
        guard abs(volumeDelta) >= 0.001 else {
            currentVolume = targetVolume
            Sound.output.volume = targetVolume
            return
        }

        // Calculate fade parameters
        let totalSteps = Int(fadeDuration * fadeUpdatesPerSecond)
        let interval = 1.0 / fadeUpdatesPerSecond

        // Create fade task
        fadeTask = Task { @MainActor [weak self] in
            for step in 1...totalSteps {
                // Check for cancellation
                guard !Task.isCancelled else { return }

                // Calculate linear progress (0.0 to 1.0)
                let progress = Float(step) / Float(totalSteps)

                // Apply exponential ease-out: starts fast, slows down at end
                // Formula: 1 - (1 - progress)^3
                let easedProgress = 1 - pow(1 - progress, 3)

                // Calculate and apply new volume
                let newVolume = startVolume + (volumeDelta * easedProgress)
                Sound.output.volume = newVolume
                self?.currentVolume = newVolume

                // Wait for next frame (unless this is the last step)
                if step < totalSteps {
                    do {
                        try await Task.sleep(for: .seconds(interval))
                    } catch {
                        // Task cancelled during sleep
                        return
                    }
                }
            }

            // Ensure exact target volume at end
            Sound.output.volume = targetVolume
            self?.currentVolume = targetVolume
            self?.fadeTask = nil
        }
    }
}
