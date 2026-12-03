import SwiftUI
import SwiftData
import Observation
import MurmurCore
import MurmurUI

enum SidebarItem: Hashable {
    case all, recent, fromWatch, queue
    case folder(UUID)
}

/// Everything the Mac windows share: what is selected, the recording in progress, and the
/// actions the toolbar, menus, menu bar item and hot key all call.
@MainActor
@Observable
final class MacSession {
    let deps: LibraryDependencies
    let container: ModelContainer
    let store: LibraryStore
    let requestMicrophone: () async -> Void

    var sidebar: SidebarItem = .all {
        didSet { if sidebar != oldValue { multi.end() } }
    }
    var selectedNoteID: UUID?
    /// Notes ticked with Command-click or Shift-click. Two or more replace the note view.
    var multi = NoteSelection()
    var searchText = ""
    var searchFocusTick = 0
    /// True while the search field is being typed in, so Space is not taken as Play.
    var searchIsFocused = false
    var showInspector = true
    var exportNote: Note?
    var showPaywall = false
    var showModelDownload = false
    var isDropTargeted = false
    var dropCount = 0
    var message: String?
    private(set) var recorder: RecordingController?

    init(deps: LibraryDependencies, container: ModelContainer, requestMicrophone: @escaping () async -> Void = {}) {
        self.deps = deps
        self.container = container
        self.store = LibraryStore(context: container.mainContext, files: deps.files)
        self.requestMicrophone = requestMicrophone
    }

    var context: ModelContext { container.mainContext }
    var isRecording: Bool {
        guard let state = recorder?.state else { return false }
        return state == .recording || state == .paused
    }

    // MARK: Library

    var selectedNote: Note? {
        guard let id = selectedNoteID else { return nil }
        let all = (try? context.fetch(FetchDescriptor<Note>())) ?? []
        return all.first { $0.id == id }
    }

    /// Opens the export sheet, or the paywall when part of the note is locked.
    func requestExport(_ note: Note) {
        if FreeTier.lockedCount(note.segments, isPro: deps.entitlements.isPro) > 0 {
            showPaywall = true
        } else {
            exportNote = note
        }
    }

    func select(_ note: Note) {
        multi.end()
        selectedNoteID = note.id
    }

    // MARK: Several notes (Command-click and Shift-click)

    /// Command-click: adds or removes one note. The note that is open counts as the first.
    func toggleMulti(_ note: Note) {
        if !multi.isActive {
            multi.begin()
            if let id = selectedNoteID { multi.toggle(id) }
        }
        multi.toggle(note.id)
        if multi.isEmpty { multi.end() }
    }

    /// Shift-click: everything between the open note and this one.
    func extendSelection(to note: Note, in visible: [Note]) {
        guard let anchor = selectedNoteID else {
            select(note)
            return
        }
        multi.selectRange(from: anchor, to: note.id, in: visible.map(\.id))
    }

    func pickedNotes(from visible: [Note]) -> [Note] {
        multi.picked(from: visible, id: \.id)
    }

    func deletePicked(from visible: [Note]) {
        let picked = pickedNotes(from: visible)
        if let id = selectedNoteID, picked.contains(where: { $0.id == id }) { selectedNoteID = nil }
        store.delete(picked)
        multi.end()
    }

    /// Writes one text file per ticked note into a folder the person picks.
    func saveTextFiles(from visible: [Note]) {
        let picked = pickedNotes(from: visible)
        guard !picked.isEmpty else { return }
        if FreeTier.anyLocked(picked, isPro: deps.entitlements.isPro) {
            showPaywall = true
            return
        }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Save Here"
        panel.message = "Choose where to save \(picked.count) text files."
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        do {
            let sources = try ExportService(files: deps.files).prepareTextFiles(notes: picked)
            var saved: [URL] = []
            for source in sources {
                let target = Self.freeName(for: source.lastPathComponent, in: folder)
                try FileManager.default.copyItem(at: source, to: target)
                saved.append(target)
            }
            if saved.isEmpty {
                message = "Only notes with a finished transcript can be saved."
            } else {
                NSWorkspace.shared.activateFileViewerSelecting(saved)
            }
        } catch {
            message = error.localizedDescription
        }
    }

    /// "Standup.txt", then "Standup 2.txt" and so on, so nothing in the folder is overwritten.
    private static func freeName(for name: String, in folder: URL) -> URL {
        let base = (name as NSString).deletingPathExtension
        let ext = (name as NSString).pathExtension
        var candidate = folder.appendingPathComponent(name)
        var number = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent("\(base) \(number).\(ext)")
            number += 1
        }
        return candidate
    }

    func focusSearch() {
        searchFocusTick += 1
    }

    /// Notes for the current sidebar item and search text.
    func visibleNotes(from all: [Note]) -> [Note] {
        var notes: [Note]
        switch sidebar {
        case .all, .queue: notes = all
        case .recent: notes = NoteFilter.recent(all)
        case .fromWatch: notes = NoteFilter.fromWatch(all)
        case .folder(let id): notes = NoteFilter.filter(all, folderID: id)
        }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            notes = notes.filter {
                $0.title.localizedStandardContains(query) || $0.transcript.localizedStandardContains(query)
            }
        }
        return notes
    }

    func title(for item: SidebarItem, folders: [Folder]) -> String {
        switch item {
        case .all: "All notes"
        case .recent: "Recent"
        case .fromWatch: "From Apple Watch"
        case .queue: "Queue"
        case .folder(let id): folders.first { $0.id == id }?.name ?? "Folder"
        }
    }

    // MARK: Recording

    func startRecording() {
        guard recorder == nil else { return }
        guard deps.models.isReady else {
            showModelDownload = true
            return
        }
        let noteStore = RecordingNoteStore(context: context, files: deps.files)
        let settings = deps.settings
        noteStore.defaultFolder = { settings.defaultFolderID }
        let controller = RecordingController(
            engine: deps.makeRecorder(),
            store: noteStore,
            files: deps.files
        )
        recorder = controller
        Task { await controller.start() }
    }

    /// Stops, queues the note for transcription and selects it.
    func stopRecording() {
        guard let recorder else { return }
        let note = recorder.stop()
        self.recorder = nil
        if let note {
            sidebar = .all
            selectedNoteID = note.id
            deps.queue.start()
        }
    }

    func cancelRecording() {
        recorder?.cancel()
        recorder = nil
    }

    func toggleRecording() {
        if isRecording { stopRecording() } else { startRecording() }
    }

    // MARK: Import

    /// Adds audio and video files to the batch queue. Anything else is ignored.
    func importFiles(_ urls: [URL]) {
        let supported = urls.filter { $0.isFileURL && ImportFormats.isSupported($0) }
        guard !supported.isEmpty else {
            message = "Murmur can import audio and video files (MP3, M4A, WAV, MP4, MOV and more)."
            return
        }
        guard deps.models.isReady else {
            showModelDownload = true
            return
        }
        _ = deps.importer.enqueue(supported)
        sidebar = .queue
    }

    func delete(_ note: Note) {
        if selectedNoteID == note.id { selectedNoteID = nil }
        store.delete(note)
    }
}

/// Seconds as "12 min" or "1 h 5 min", for time left.
enum DurationText {
    static func remaining(_ seconds: TimeInterval) -> String {
        let minutes = Int((seconds / 60).rounded(.up))
        if seconds < 60 { return "under 1 min" }
        if minutes < 60 { return "\(minutes) min" }
        return "\(minutes / 60) h \(minutes % 60) min"
    }
}
