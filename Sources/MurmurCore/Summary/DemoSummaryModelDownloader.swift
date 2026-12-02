import Foundation

/// A fake download for previews, CI screenshots and tests.
public struct DemoSummaryModelDownloader: SummaryModelDownloader {
    public enum Mode: Sendable { case finishes, stopsHalfway, fails }

    private let mode: Mode

    public init(_ mode: Mode = .finishes) {
        self.mode = mode
    }

    public func download(_ model: SummaryModel, into folder: URL, onProgress: @escaping @Sendable (Double) -> Void) async throws {
        switch mode {
        case .finishes:
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            onProgress(1)
        case .stopsHalfway:
            onProgress(0.42)
            try await Task.sleep(nanoseconds: 3_600_000_000_000)
        case .fails:
            throw SummaryModelDownloadError.badResponse(503)
        }
    }
}

/// A generator that returns a fixed reply, for tests of the summary service.
public struct FixedGenerator: TextGenerator {
    private let reply: String

    public init(reply: String) {
        self.reply = reply
    }

    public func generate(instructions: String, prompt: String) async throws -> String { reply }
}
