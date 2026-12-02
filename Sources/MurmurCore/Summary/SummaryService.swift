import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

#if canImport(FoundationModels)
/// Apple's on-device language model (Apple Intelligence). iOS 26 and later.
@available(iOS 26.0, macOS 26.0, *)
public struct FoundationModelsGenerator: TextGenerator {
    public init() {}

    public static var availability: SummaryAvailability {
        switch SystemLanguageModel.default.availability {
        case .available:
            return .available
        case .unavailable(let reason):
            switch reason {
            case .deviceNotEligible:
                return .unavailable("This device doesn’t support Apple Intelligence.")
            case .appleIntelligenceNotEnabled:
                return .unavailable("Turn on Apple Intelligence in Settings to create summaries.")
            case .modelNotReady:
                return .unavailable("The on-device model is still getting ready. Try again later.")
            @unknown default:
                return .unavailable("Apple Intelligence isn’t available right now.")
            }
        }
    }

    public func generate(instructions: String, prompt: String) async throws -> String {
        let session = LanguageModelSession(instructions: instructions)
        do {
            return try await session.respond(to: prompt).content
        } catch let error as LanguageModelSession.GenerationError {
            switch error {
            case .guardrailViolation: throw SummaryError.refused
            default: throw SummaryError.failed
            }
        }
    }
}
#endif

/// The downloadable model, for devices without Apple Intelligence. The app provides `makeGenerator`
/// (it needs the MLX package, which MurmurCore does not link).
public struct LocalSummaryOption: Sendable {
    public let model: SummaryModel
    public let location: SummaryModelLocation
    public let makeGenerator: @Sendable (URL) -> TextGenerator

    public init(model: SummaryModel = .standard, location: SummaryModelLocation, makeGenerator: @escaping @Sendable (URL) -> TextGenerator) {
        self.model = model
        self.location = location
        self.makeGenerator = makeGenerator
    }
}

/// The summary service the app uses: Apple's on-device model where it exists. Otherwise the
/// downloadable model, once the person has downloaded it; until then `.needsDownload`.
public struct OnDeviceSummaryService: SummaryService {
    private let local: LocalSummaryOption?

    public init(local: LocalSummaryOption? = nil) {
        self.local = local
    }

    /// Apple's side only: nil when it can write summaries, otherwise why not.
    private var appleReason: String? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            switch FoundationModelsGenerator.availability {
            case .available: return nil
            case .unavailable(let reason): return reason
            case .needsDownload: return nil
            }
        }
        #endif
        return "Summaries need iOS 26 and a device with Apple Intelligence."
    }

    public var availability: SummaryAvailability {
        guard let reason = appleReason else { return .available }
        guard let local else { return .unavailable(reason) }
        if local.location.readyFolder(for: local.model) != nil { return .available }
        return local.model.isSupported() ? .needsDownload : .unavailable(reason)
    }

    public func summarize(
        segments: [TranscriptSegment],
        speakerNames: [String],
        template: SummaryTemplate,
        onProgress: @escaping @Sendable (String) -> Void
    ) async throws -> NoteSummary {
        if appleReason == nil {
            #if canImport(FoundationModels)
            if #available(iOS 26.0, macOS 26.0, *) {
                var summary = try await Summarizer(generator: FoundationModelsGenerator())
                    .summarize(segments: segments, speakerNames: speakerNames, template: template, onProgress: onProgress)
                summary.model = "Apple Intelligence"
                return summary
            }
            #endif
        }
        guard let local else { throw SummaryError.unavailable }
        guard let folder = local.location.readyFolder(for: local.model) else { throw SummaryError.needsDownload }
        onProgress("Loading the summary model…")
        // A small model reads less at a time, so the parts are shorter than for Apple's.
        var summary = try await Summarizer(generator: CleaningGenerator(local.makeGenerator(folder)), maxChunkCharacters: 4_000)
            .summarize(segments: segments, speakerNames: speakerNames, template: template, onProgress: onProgress)
        summary.model = local.model.title
        return summary
    }
}
