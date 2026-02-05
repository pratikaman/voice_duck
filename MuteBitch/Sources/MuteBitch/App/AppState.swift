import Foundation
import Observation

/// Centralized application state with UserDefaults persistence.
///
/// Manages the enabled state and duck level for the Mute Bitch app.
/// Changes are automatically persisted to UserDefaults.
@Observable
final class AppState {
    /// Whether speech detection is enabled.
    /// When enabled, the app will listen for speech and duck volume.
    var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: "isEnabled") }
    }

    /// The volume level to duck to when speech is detected.
    /// Range: 0.0 (mute) to 1.0 (full volume), default 0.20 (20%).
    var duckLevel: Double {
        didSet { UserDefaults.standard.set(duckLevel, forKey: "duckLevel") }
    }

    init() {
        // Load saved values or use defaults
        self.isEnabled = UserDefaults.standard.object(forKey: "isEnabled") as? Bool ?? true
        self.duckLevel = UserDefaults.standard.object(forKey: "duckLevel") as? Double ?? 0.20
    }
}
