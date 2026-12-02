import Foundation
import Observation

/// Drives the Summary tab: availability, the chosen template, and one generation at a time.
@MainActor
@Observable
public final class SummaryController {
    public enum State: Equatable {
        case idle
        case generating(String)
        case failed(String)
    }

    public private(set) var state: State = .idle
    public var template: SummaryTemplate = .meeting

    @ObservationIgnored private let service: SummaryService
    @ObservationIgnored private var task: Task<NoteSummary?, Never>?
    /// The optional model download. Views watch it so the tab updates when the download finishes.
    public let models: SummaryModelManager?

    public init(service: SummaryService, models: SummaryModelManager? = nil) {
        self.service = service
        self.models = models
    }

    public var availability: SummaryAvailability {
        _ = models?.state   // reading it makes SwiftUI refresh this value when the download changes
        return service.availability
    }
    public var isGenerating: Bool {
        if case .generating = state { return true }
        return false
    }

    /// Creates a summary of the note's transcript. The caller saves the result.
    /// - Returns: `nil` when it failed (see `state`) or was cancelled.
    public func generate(segments: [TranscriptSegment], speakerNames: [String]) async -> NoteSummary? {
        guard !isGenerating else { return nil }
        switch service.availability {
        case .available: break
        case .needsDownload:
            state = .failed(SummaryError.needsDownload.errorDescription ?? "")
            return nil
        case .unavailable(let reason):
            state = .failed(reason)
            return nil
        }
        guard !segments.isEmpty else {
            state = .failed(SummaryError.emptyTranscript.errorDescription ?? "")
            return nil
        }
        state = .generating("Starting…")
        let template = self.template
        let service = self.service
        let work = Task { () -> NoteSummary? in
            do {
                let summary = try await service.summarize(segments: segments, speakerNames: speakerNames, template: template) { message in
                    Task { @MainActor [weak self] in
                        guard let self, self.isGenerating else { return }
                        self.state = .generating(message)
                    }
                }
                return summary
            } catch is CancellationError {
                return nil
            } catch {
                await MainActor.run { [weak self] in
                    self?.state = .failed((error as? LocalizedError)?.errorDescription ?? SummaryError.failed.errorDescription ?? "")
                }
                return nil
            }
        }
        task = work
        let result = await work.value
        task = nil
        if result != nil || !isFailed { state = .idle }
        return result
    }

    public func cancel() {
        task?.cancel()
    }

    public func dismissError() {
        if isFailed { state = .idle }
    }

    private var isFailed: Bool {
        if case .failed = state { return true }
        return false
    }
}
