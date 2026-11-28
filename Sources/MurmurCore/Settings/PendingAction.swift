import Foundation

/// Something outside the app (a Shortcut, the Action button) asked Murmur to do.
///
/// The request is left in UserDefaults and the app picks it up when it comes to the front.
/// A request older than `maxAge` is ignored, so a stale one can never start a recording
/// the person no longer expects.
public enum PendingAction: String, Sendable {
    case startRecording

    public static let maxAge: TimeInterval = 60

    private static let actionKey = "pendingAction.name"
    private static let dateKey = "pendingAction.date"

    public static func post(_ action: PendingAction, now: Date = Date(), defaults: UserDefaults = .standard) {
        defaults.set(action.rawValue, forKey: actionKey)
        defaults.set(now.timeIntervalSince1970, forKey: dateKey)
    }

    /// Returns the waiting request, if it is recent, and clears it either way.
    public static func take(now: Date = Date(), defaults: UserDefaults = .standard) -> PendingAction? {
        let name = defaults.string(forKey: actionKey)
        let posted = defaults.double(forKey: dateKey)
        defaults.removeObject(forKey: actionKey)
        defaults.removeObject(forKey: dateKey)
        guard let name, let action = PendingAction(rawValue: name) else { return nil }
        guard now.timeIntervalSince1970 - posted <= maxAge else { return nil }
        return action
    }
}

/// The text a "Get latest transcript" Shortcut hands back. Free users get only what the app
/// itself shows them, so a Shortcut is not a way around the paywall.
public enum LatestTranscript {
    public static func text(from notes: [Note], isPro: Bool) -> String? {
        let ready = notes.filter { $0.status == .ready }
        guard let note = ready.max(by: { $0.createdAt < $1.createdAt }) else { return nil }
        let segments = FreeTier.visible(note.segments, isPro: isPro)
        let text: String
        if segments.isEmpty {
            text = isPro ? note.transcript : ""
        } else {
            text = segments.map(\.text).joined(separator: "\n")
        }
        return text.isEmpty ? nil : text
    }
}
