import Foundation
import Observation
import SwiftData

/// Transcribes notes with status `.queued`, one at a time, and saves the result.
///
/// If no engine is available yet (the model is not downloaded) notes simply stay queued.
@MainActor
@Observable
public final class TranscriptionQueue {
    public private(set) var currentNoteID: UUID?
    public private(set) var fraction: Double = 0
    public private(set) var previewSegments: [TranscriptSegment] = []
    public private(set) var etaSeconds: TimeInterval?
    /// Audio seconds transcribed per second of work for the current note (the Mac queue's speed column).
    public private(set) var speedFactor: Double?
    public private(set) var lastFailure: String?
    /// True while the speaker model works, after the words are done.
    public private(set) var isFindingSpeakers = false
    /// Why the last note has no speaker labels, when the person asked for them.
    public private(set) var speakerNote: String?

    public var isRunning: Bool { task != nil }

    private let context: ModelContext
    private let engineProvider: @MainActor () -> TranscriptionEngine?
    private let files: AudioFileStore
    private let language: String?
    /// Optional preferences: the language to use and whether to delete audio when done.
    @ObservationIgnored public var settings: AppSettings?
    /// Re-encodes audio from the first URL into the second (an `.m4a`). Set by the app; when it
    /// is `nil` audio is kept as recorded. Used when the audio format setting is M4A.
    @ObservationIgnored public var audioCompactor: (@Sendable (URL, URL) async throws -> Void)?
    /// Finds who spoke when. Set by the app; with `nil` notes are never labelled.
    @ObservationIgnored public var speakerDiarizer: SpeakerDiarizing?
    /// Asked before the speaker model would be downloaded (for example: not on mobile data).
    @ObservationIgnored public var allowSpeakerModelDownload: @MainActor () -> Bool = { true }
    /// Called with `true` when the queue starts real work and `false` when it stops. The app uses
    /// it to keep the screen awake and ask the system for extra time if the app is backgrounded.
    @ObservationIgnored public var onBusyChange: (@MainActor (Bool) -> Void)?
    private let now: @Sendable () -> Date
    private var task: Task<Void, Never>?

    public init(
        context: ModelContext,
        files: AudioFileStore,
        language: String? = nil,
        now: @escaping @Sendable () -> Date = { Date() },
        engineProvider: @escaping @MainActor () -> TranscriptionEngine?
    ) {
        self.context = context
        self.files = files
        self.language = language
        self.now = now
        self.engineProvider = engineProvider
    }

    /// Starts working through the queue in the background. Does nothing if already running.
    public func start() {
        guard task == nil else { return }
        task = Task {
            await self.processQueued()
            self.task = nil
        }
    }

    /// Language code meaning "detect it" for `retranscribe`.
    public static let autoDetect = "auto"
    @ObservationIgnored private var languageOverrides: [UUID: String] = [:]

    /// Transcribes a finished or failed note again from its recording, in the given language
    /// (`nil` detects it). The old text, and the speaker names that belonged to it, are replaced
    /// when the new transcript is ready. Returns `false` when the recording is no longer here.
    @discardableResult
    public func retranscribe(_ note: Note, language: String?) -> Bool {
        guard note.status == .ready || note.status == .failed,
              let name = note.audioFileName, files.exists(name) else { return false }
        languageOverrides[note.id] = language ?? Self.autoDetect
        note.speakerNames = []
        note.status = .queued
        save()
        start()
        return true
    }

    /// Stops the current transcription. The note goes back to `.queued`.
    public func cancel() {
        task?.cancel()
    }

    /// Transcribes every queued note, oldest first. Returns when the queue is empty, no engine
    /// is available, or the task is cancelled.
    public func processQueued() async {
        requeueStale()
        var busy = false
        defer { if busy { onBusyChange?(false) } }
        while !Task.isCancelled {
            guard let note = nextQueuedNote() else { return }
            guard let engine = engineProvider() else { return }
            if !busy {
                busy = true
                onBusyChange?(true)
            }
            if await transcribe(note, with: engine) == false { return }
        }
    }

    // MARK: - One note

    /// - Returns: `false` when the work was cancelled and the queue should stop.
    private func transcribe(_ note: Note, with engine: TranscriptionEngine) async -> Bool {
        guard let name = note.audioFileName, files.exists(name) else {
            note.status = .failed
            lastFailure = "The audio file for “\(note.title)” is missing."
            save()
            return true
        }

        let noteID = note.id
        note.status = .transcribing
        save()
        currentNoteID = noteID
        fraction = 0
        previewSegments = []
        etaSeconds = nil
        speedFactor = nil
        lastFailure = nil
        let started = now()
        let estimator = ETAEstimator(start: started)
        let clock = now
        let totalSeconds = note.duration

        var cancelled = false
        var chosenLanguage = settings?.language ?? language
        if let override = languageOverrides[noteID] {
            chosenLanguage = override == Self.autoDetect ? nil : override
        }
        let options = TranscriptionOptions(language: chosenLanguage, vocabulary: dictionaryTerms())
        do {
            let output = try await engine.transcribe(
                audioURL: files.url(for: name),
                duration: note.duration,
                options: options
            ) { update in
                Task { @MainActor [weak self] in
                    guard let self, self.currentNoteID == noteID else { return }
                    self.fraction = max(self.fraction, min(1, update.fraction))
                    self.previewSegments = update.segments
                    self.etaSeconds = estimator.remaining(fraction: self.fraction, at: clock())
                    self.speedFactor = RealtimeFactor.value(
                        audioSeconds: totalSeconds * self.fraction,
                        elapsed: clock().timeIntervalSince(started)
                    )
                }
            }
            try Task.checkCancellation()
            // Spoken punctuation first, so the speaker labels go on the final lines.
            var spoken = output.segments
            if settings?.spokenCommands == true, SpokenCommands.supports(language: output.language ?? chosenLanguage) {
                spoken = SpokenCommands.apply(to: spoken)
            }
            // Speakers are found before the audio can be deleted below.
            let segments = await labelSpeakers(spoken, audioURL: files.url(for: name), duration: note.duration)
            try Task.checkCancellation()
            note.segments = segments
            note.transcript = segments.joinedText
            note.language = output.language
            note.status = .ready
            if settings?.deleteAudioAfterTranscribing == true, !output.segments.isEmpty {
                files.delete(name)
                note.audioFileName = nil
            }
            fraction = 1
            etaSeconds = 0
            previewSegments = segments
        } catch is CancellationError {
            cancelled = true
            note.status = .queued
        } catch {
            if Task.isCancelled {
                cancelled = true
                note.status = .queued
            } else {
                note.status = .failed
                lastFailure = error.localizedDescription
            }
        }
        // A one-off language choice (see `retranscribe`) lasts until the note is done or failed.
        if note.status != .queued { languageOverrides[noteID] = nil }
        save()
        if note.status == .ready { await compactAudio(of: note) }
        currentNoteID = nil
        return !cancelled
    }

    /// Adds speaker labels when the person turned them on. This never fails the note: if speakers
    /// cannot be found the transcript is kept as it is and `speakerNote` says why.
    private func labelSpeakers(_ segments: [TranscriptSegment], audioURL: URL, duration: TimeInterval) async -> [TranscriptSegment] {
        speakerNote = nil
        guard settings?.detectSpeakers == true, let diarizer = speakerDiarizer, !segments.isEmpty else { return segments }
        let length = duration > 0 ? duration : (segments.last?.end ?? 0)
        guard length <= SpeakerAssigner.maxDuration else {
            speakerNote = "Speakers were not detected: the recording is longer than an hour."
            return segments
        }
        guard diarizer.isModelAvailable || allowSpeakerModelDownload() else {
            speakerNote = "Speakers were not detected: connect to Wi‑Fi to download the speaker model."
            return segments
        }
        isFindingSpeakers = true
        defer { isFindingSpeakers = false }
        do {
            let turns = try await diarizer.diarize(audioURL: audioURL, duration: length)
            return SpeakerAssigner.assign(segments, turns: turns)
        } catch {
            if !Task.isCancelled { speakerNote = "Speakers could not be detected." }
            return segments
        }
    }

    /// Replaces the recording with a much smaller `.m4a`. The original is deleted only after the
    /// new file exists and is not empty, so a failed conversion never loses audio.
    private func compactAudio(of note: Note) async {
        guard settings?.audioFormat == .m4a, let compactor = audioCompactor,
              let name = note.audioFileName, !name.hasSuffix(".m4a"), files.exists(name) else { return }
        let newName = files.newFileName(ext: "m4a")
        let destination = files.url(for: newName)
        do {
            try await compactor(files.url(for: name), destination)
            let size = (try? destination.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            guard size > 0, note.audioFileName == name else {
                files.delete(newName)
                return
            }
            note.audioFileName = newName
            files.delete(name)
            save()
        } catch {
            files.delete(newName)
        }
    }

    // MARK: - Helpers

    /// A note still marked `.transcribing` while nothing is running was cut off by the app
    /// being killed. Put it back in the queue.
    private func requeueStale() {
        guard currentNoteID == nil else { return }
        let all = (try? context.fetch(FetchDescriptor<Note>())) ?? []
        var changed = false
        for note in all where note.status == .transcribing && isOnThisDevice(note) {
            note.status = .queued
            changed = true
        }
        if changed { save() }
    }

    private func nextQueuedNote() -> Note? {
        let all = (try? context.fetch(FetchDescriptor<Note>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        return all.first { $0.status == .queued && isOnThisDevice($0) }
    }

    /// With iCloud sync on, queued notes recorded on another device arrive here too. Only the
    /// device that holds the audio transcribes it, so nothing is done twice or marked failed here.
    private func isOnThisDevice(_ note: Note) -> Bool {
        guard settings?.isSyncActive == true else { return true }
        guard let name = note.audioFileName else { return false }
        return files.exists(name)
    }

    private func dictionaryTerms() -> [String] {
        let words = (try? context.fetch(FetchDescriptor<DictionaryWord>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        return words.map(\.term).filter { !$0.isEmpty }
    }

    private func save() {
        try? context.save()
    }
}
