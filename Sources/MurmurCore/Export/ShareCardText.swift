import Foundation

/// The words on a share card: a quote from a transcript, who said it, and when.
public enum ShareCardText {
    /// Longer quotes are cut at a word so the card stays readable.
    public static let maxQuoteLength = 240

    /// How big the quote is set. Short quotes get big type.
    public enum SizeClass: Equatable, Sendable {
        case large, medium, small
    }

    /// One tidy paragraph: line breaks become spaces, and a long quote ends with "…" at a word.
    public static func quote(_ text: String) -> String {
        let flat = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard flat.count > maxQuoteLength else { return flat }
        let cut = String(flat.prefix(maxQuoteLength))
        let atWord = cut.lastIndex(of: " ").map { String(cut[..<$0]) } ?? cut
        let trimmed = atWord.trimmingCharacters(in: CharacterSet(charactersIn: " ,;:.-–—"))
        return trimmed + "…"
    }

    public static func sizeClass(for quote: String) -> SizeClass {
        switch quote.count {
        case ..<90: .large
        case ..<170: .medium
        default: .small
        }
    }

    /// "Ana · 02:41", or just "02:41" when no speaker is known.
    public static func byline(speaker: String?, timestamp: TimeInterval) -> String {
        let time = Timecode.format(timestamp)
        guard let speaker, !speaker.trimmingCharacters(in: .whitespaces).isEmpty else { return time }
        return "\(speaker) · \(time)"
    }

    /// A file name for the picture, safe for the share sheet: "Weekly sync quote.png".
    public static func fileName(forTitle title: String) -> String {
        let unsafe = CharacterSet(charactersIn: "/\\:?*\"<>|").union(.controlCharacters)
        let cleaned = title
            .components(separatedBy: unsafe).joined(separator: " ")
            .split(separator: " ").joined(separator: " ")
        let base = cleaned.isEmpty ? "Murmur" : String(cleaned.prefix(40)).trimmingCharacters(in: .whitespaces)
        return "\(base) quote.png"
    }
}
