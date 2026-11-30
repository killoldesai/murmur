import Foundation

/// One stretch of audio in which one voice is speaking, as a diarization model reports it.
/// `speaker` is the model's own id for that voice; it carries no order or name.
public struct SpeakerTurn: Sendable, Equatable {
    public var start: TimeInterval
    public var end: TimeInterval
    public var speaker: Int

    public init(start: TimeInterval, end: TimeInterval, speaker: Int) {
        self.start = start
        self.end = end
        self.speaker = speaker
    }
}

/// Works out who spoke when. The real implementation (SpeakerKit) is in `MurmurWhisper`;
/// tests use fakes.
public protocol SpeakerDiarizing: Sendable {
    /// `true` when the speaker model is already on this device, so no download is needed.
    var isModelAvailable: Bool { get }
    func diarize(audioURL: URL, duration: TimeInterval) async throws -> [SpeakerTurn]
}

/// Wording shared by the Settings screens.
public enum SpeakerText {
    public static let hint = "Labels who is speaking. Needs a one-time model download. Works best with 2 to 6 people; recordings over an hour are skipped."
    public static let credit = "Pyannote · CC BY 4.0"
}

public enum SpeakerAssigner {
    /// Longer recordings are skipped: the model reads the whole file into memory.
    public static let maxDuration: TimeInterval = 60 * 60

    /// A segment that overlaps no turn takes the nearest turn if it is this close (seconds).
    private static let nearestTurnLimit: TimeInterval = 1.5

    /// Gives each transcript segment the speaker who talks longest during it. Speakers are
    /// numbered in the order they first speak, so "Speaker 1" is whoever starts. When fewer than
    /// two voices are found (a solo voice memo) nothing is labelled, because one label on every
    /// line is only noise.
    public static func assign(_ segments: [TranscriptSegment], turns: [SpeakerTurn]) -> [TranscriptSegment] {
        let usable = turns.filter { $0.end > $0.start }
        guard !usable.isEmpty, !segments.isEmpty else { return segments }

        let chosen = segments.map { bestSpeaker(for: $0, in: usable) }

        var order: [Int: Int] = [:]
        for speaker in chosen.compactMap({ $0 }) where order[speaker] == nil {
            order[speaker] = order.count
        }
        guard order.count >= 2 else { return segments }

        var result = segments
        for index in result.indices {
            result[index].speakerIndex = chosen[index].flatMap { order[$0] }
        }
        return result
    }

    private static func bestSpeaker(for segment: TranscriptSegment, in turns: [SpeakerTurn]) -> Int? {
        var overlap: [Int: TimeInterval] = [:]
        for turn in turns {
            let shared = min(segment.end, turn.end) - max(segment.start, turn.start)
            if shared > 0 { overlap[turn.speaker, default: 0] += shared }
        }
        if let best = overlap.max(by: { $0.value == $1.value ? $0.key > $1.key : $0.value < $1.value }) {
            return best.key
        }
        // No overlap: use the closest turn, but only when it is very close.
        let nearest = turns.min { gap(segment, $0) < gap(segment, $1) }
        guard let nearest, gap(segment, nearest) <= nearestTurnLimit else { return nil }
        return nearest.speaker
    }

    private static func gap(_ segment: TranscriptSegment, _ turn: SpeakerTurn) -> TimeInterval {
        max(segment.start - turn.end, turn.start - segment.end, 0)
    }
}
