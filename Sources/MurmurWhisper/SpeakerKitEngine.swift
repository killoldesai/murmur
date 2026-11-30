import Foundation
import MurmurCore
import SpeakerKit
import WhisperKit

/// Finds who spoke when with SpeakerKit (Pyannote, on the device). The speaker model is downloaded
/// from Hugging Face the first time speakers are detected (the same host as the Whisper model),
/// then kept; later runs make no network request.
///
/// The Pyannote community model is licensed CC BY 4.0, which needs credit: see Settings, About.
public actor SpeakerKitEngine: SpeakerDiarizing {
    private let downloadBase: URL
    private let defaults: UserDefaults
    private var kit: SpeakerKit?

    private static let folderKey = "speaker.model.folder"

    public init(downloadBase: URL, defaults: UserDefaults = .standard) {
        self.downloadBase = downloadBase
        self.defaults = defaults
    }

    public nonisolated var isModelAvailable: Bool { storedFolder() != nil }

    public func diarize(audioURL: URL, duration: TimeInterval) async throws -> [SpeakerTurn] {
        try Task.checkCancellation()
        let kit = try await loadedKit()
        try Task.checkCancellation()
        let audio = try AudioProcessor.loadAudioAsFloatArray(fromPath: audioURL.path)
        let result = try await kit.diarize(audioArray: audio)
        try Task.checkCancellation()
        return result.segments.compactMap { segment in
            guard let id = segment.speaker.speakerId else { return nil }
            return SpeakerTurn(start: Double(segment.startTime), end: Double(segment.endTime), speaker: id)
        }
    }

    // MARK: - Model

    private func loadedKit() async throws -> SpeakerKit {
        if let kit { return kit }
        let created: SpeakerKit
        if let folder = storedFolder() {
            created = try await SpeakerKit(PyannoteConfig(modelFolder: folder.path, download: false, verbose: false))
        } else {
            try FileManager.default.createDirectory(at: downloadBase, withIntermediateDirectories: true)
            created = try await SpeakerKit(PyannoteConfig(downloadBase: downloadBase.path, download: true, verbose: false))
            if let folder = created.diarizer.modelFolder {
                defaults.set(relativePath(of: folder), forKey: Self.folderKey)
            }
        }
        kit = created
        return created
    }

    /// The model folder, when it was downloaded before and is still on disk.
    private nonisolated func storedFolder() -> URL? {
        guard let stored = defaults.string(forKey: Self.folderKey) else { return nil }
        let url = stored.hasPrefix("/")
            ? URL(fileURLWithPath: stored)
            : downloadBase.appendingPathComponent(stored, isDirectory: true)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Stored relative to the base folder because the app container's absolute path can change.
    private nonisolated func relativePath(of url: URL) -> String {
        let base = downloadBase.resolvingSymlinksInPath().path
        let full = url.resolvingSymlinksInPath().path
        if full.hasPrefix(base + "/") { return String(full.dropFirst(base.count + 1)) }
        return full
    }
}
