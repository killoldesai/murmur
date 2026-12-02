import Foundation

extension TranscriptionLanguage {
    /// Said under "Auto-detect": guessing wrong is the most common complaint about transcription apps.
    public static let autoDetectHint = "Guesses the language of each recording. It can get short or noisy clips wrong."

    /// The language of the device (from Settings > General > Language & Region) when Whisper
    /// supports it, otherwise auto-detect. "pt-BR" and "zh-Hans-CN" count as "pt" and "zh".
    public static func suggested(preferred: [String] = Locale.preferredLanguages) -> TranscriptionLanguage {
        for tag in preferred {
            let code = tag.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map { String($0).lowercased() }
            // Whisper calls Hebrew "he"; old iOS tags can still say "iw".
            let normalized = code == "iw" ? "he" : code
            if let match = all.first(where: { $0.code != nil && $0.code == normalized }) { return match }
        }
        return all[0]
    }

    /// The list for onboarding: the device language first (if supported), then auto-detect, then the rest.
    public static func ordered(suggested: TranscriptionLanguage) -> [TranscriptionLanguage] {
        guard suggested.code != nil else { return all }
        return [suggested] + all.filter { $0 != suggested }
    }
}
