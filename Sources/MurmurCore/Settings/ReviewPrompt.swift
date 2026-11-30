import Foundation

/// Decides when to ask for an App Store rating. The ask comes right after the person opens a
/// transcript that just finished (a good moment), never on the first one, and not again for months.
/// iOS shows the system prompt at most three times a year no matter what is asked.
public enum ReviewPrompt {
    public static let minimumTranscripts = 2
    public static let minimumGap: TimeInterval = 120 * 24 * 60 * 60

    private static let countKey = "reviewPrompt.transcriptsOpened"
    private static let lastKey = "reviewPrompt.lastAsked"

    /// Call when a freshly finished transcript is opened. Returns `true` when the rating prompt
    /// should be requested now (and remembers that it was).
    public static func transcriptOpened(now: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        let count = defaults.integer(forKey: countKey) + 1
        defaults.set(count, forKey: countKey)
        guard count >= minimumTranscripts else { return false }
        if let last = defaults.object(forKey: lastKey) as? Date, now.timeIntervalSince(last) < minimumGap {
            return false
        }
        defaults.set(now, forKey: lastKey)
        return true
    }
}
