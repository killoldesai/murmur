import Foundation
import Observation

public enum SummaryModelState: Equatable, Sendable {
    case notDownloaded
    case downloading(Double)
    case ready
    case failed(String)
}

public protocol SummaryModelDownloader: Sendable {
    /// Downloads every file of `model` into `folder`. `onProgress` reports 0...1 and may be called
    /// from any thread. Files that are already complete in `folder` are kept.
    func download(_ model: SummaryModel, into folder: URL, onProgress: @escaping @Sendable (Double) -> Void) async throws
}

/// Where the downloaded model is kept, and whether it is complete. Safe to ask from any thread,
/// because the summary service checks it without waiting for the main actor.
public struct SummaryModelLocation: @unchecked Sendable {
    private let baseDirectory: URL
    private let defaults: UserDefaults

    public init(baseDirectory: URL, defaults: UserDefaults = .standard) {
        self.baseDirectory = baseDirectory
        self.defaults = defaults
    }

    public func folder(for model: SummaryModel) -> URL {
        baseDirectory.appendingPathComponent("Summary", isDirectory: true)
            .appendingPathComponent(model.folderName, isDirectory: true)
    }

    /// The folder when the download finished and the files are still there.
    public func readyFolder(for model: SummaryModel) -> URL? {
        guard defaults.bool(forKey: Self.key(model)) else { return nil }
        let url = folder(for: model)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func markReady(_ model: SummaryModel) { defaults.set(true, forKey: Self.key(model)) }

    func remove(_ model: SummaryModel) {
        defaults.removeObject(forKey: Self.key(model))
        try? FileManager.default.removeItem(at: folder(for: model))
    }

    private static func key(_ model: SummaryModel) -> String { "summaryModel.ready.\(model.id)" }
}

/// Owns the optional summary model's download, for devices without Apple Intelligence.
@MainActor
@Observable
public final class SummaryModelManager {
    public private(set) var state: SummaryModelState = .notDownloaded
    public let model: SummaryModel

    @ObservationIgnored private let downloader: SummaryModelDownloader
    @ObservationIgnored private let location: SummaryModelLocation
    @ObservationIgnored private let wifiOnly: @MainActor () -> Bool
    @ObservationIgnored private let isOnExpensiveNetwork: @MainActor () -> Bool
    @ObservationIgnored private let physicalMemory: UInt64
    @ObservationIgnored private var task: Task<Void, Never>?
    /// Bumped on every start and cancel so a stale download can never touch the state.
    @ObservationIgnored private var generation = 0

    public init(
        downloader: SummaryModelDownloader,
        location: SummaryModelLocation,
        model: SummaryModel = .standard,
        wifiOnly: @escaping @MainActor () -> Bool = { true },
        isOnExpensiveNetwork: @escaping @MainActor () -> Bool = { false },
        physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory
    ) {
        self.downloader = downloader
        self.location = location
        self.model = model
        self.wifiOnly = wifiOnly
        self.isOnExpensiveNetwork = isOnExpensiveNetwork
        self.physicalMemory = physicalMemory
        state = location.readyFolder(for: model) != nil ? .ready : .notDownloaded
    }

    public var isReady: Bool { state == .ready }
    public var isSupported: Bool { model.isSupported(physicalMemory: physicalMemory) }
    public var isDownloading: Bool {
        if case .downloading = state { return true }
        return false
    }

    public func start() {
        guard isSupported, !isDownloading, !isReady else { return }
        if wifiOnly() && isOnExpensiveNetwork() {
            state = .failed("You’re on mobile data. Connect to Wi‑Fi, or turn off “Download on Wi‑Fi only” in Settings.")
            return
        }
        generation += 1
        let gen = generation
        let model = self.model
        let folder = location.folder(for: model)
        state = .downloading(0)
        task = Task { [downloader] in
            do {
                try await downloader.download(model, into: folder) { fraction in
                    Task { @MainActor [weak self] in self?.report(fraction, generation: gen) }
                }
                self.finish(generation: gen)
            } catch {
                self.fail(error, generation: gen)
            }
        }
    }

    public func cancel() {
        guard isDownloading else { return }
        generation += 1
        task?.cancel()
        state = .notDownloaded
    }

    /// Removes the model to free the space.
    public func delete() {
        guard !isDownloading else { return }
        location.remove(model)
        state = .notDownloaded
    }

    public func dismissError() {
        if case .failed = state { state = .notDownloaded }
    }

    // MARK: - Internals

    private func report(_ fraction: Double, generation gen: Int) {
        guard gen == generation, case .downloading(let current) = state else { return }
        let clamped = min(1, max(0, fraction))
        if clamped > current { state = .downloading(clamped) }
    }

    private func finish(generation gen: Int) {
        guard gen == generation else { return }
        location.markReady(model)
        state = location.readyFolder(for: model) != nil ? .ready : .notDownloaded
    }

    private func fail(_ error: Error, generation gen: Int) {
        guard gen == generation else { return }
        if error is CancellationError { state = .notDownloaded; return }
        state = .failed("The download didn’t finish: \(error.localizedDescription) Check your connection and try again.")
    }
}
