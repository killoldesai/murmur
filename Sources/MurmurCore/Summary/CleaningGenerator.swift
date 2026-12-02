import Foundation

/// Removes the "thinking" some open models print before the answer (`<think> … </think>`).
public enum ThinkingStripper {
    public static func strip(_ text: String) -> String {
        var out = text
        // Complete blocks.
        while let open = out.range(of: "<think>"),
              let close = out.range(of: "</think>", options: [], range: open.upperBound..<out.endIndex) {
            out.removeSubrange(open.lowerBound..<close.upperBound)
        }
        // A reply that starts inside a block the chat template already opened.
        if let close = out.range(of: "</think>") {
            out.removeSubrange(out.startIndex..<close.upperBound)
        }
        // A block that never closed (the model ran out of room while thinking): nothing usable after it.
        if let open = out.range(of: "<think>") {
            out.removeSubrange(open.lowerBound..<out.endIndex)
        }
        return out.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Wraps a generator and cleans its replies. An empty reply is an error, not an empty summary.
public struct CleaningGenerator: TextGenerator {
    private let inner: TextGenerator

    public init(_ inner: TextGenerator) {
        self.inner = inner
    }

    public func generate(instructions: String, prompt: String) async throws -> String {
        let reply = ThinkingStripper.strip(try await inner.generate(instructions: instructions, prompt: prompt))
        guard !reply.isEmpty else { throw SummaryError.failed }
        return reply
    }
}
