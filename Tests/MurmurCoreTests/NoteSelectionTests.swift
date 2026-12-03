import XCTest
import SwiftData
@testable import MurmurCore

final class NoteSelectionTests: XCTestCase {
    private let a = UUID(), b = UUID(), c = UUID()

    func testStartsInactiveAndEmpty() {
        let selection = NoteSelection()
        XCTAssertFalse(selection.isActive)
        XCTAssertTrue(selection.isEmpty)
        XCTAssertEqual(selection.title, "Select notes")
    }

    func testToggleAndTitle() {
        var selection = NoteSelection()
        selection.begin()
        XCTAssertTrue(selection.isActive)
        selection.toggle(a)
        selection.toggle(b)
        XCTAssertEqual(selection.count, 2)
        XCTAssertEqual(selection.title, "2 selected")
        selection.toggle(a)
        XCTAssertFalse(selection.contains(a))
        XCTAssertTrue(selection.contains(b))
    }

    func testToggleAllSelectsThenClears() {
        var selection = NoteSelection()
        selection.begin()
        selection.toggle(a)
        selection.toggleAll([a, b, c])
        XCTAssertEqual(selection.count, 3)
        XCTAssertTrue(selection.isAll(of: [a, b, c]))
        selection.toggleAll([a, b, c])
        XCTAssertTrue(selection.isEmpty)
        XCTAssertFalse(selection.isAll(of: []))
    }

    func testRangeIsTickedInEitherDirection() {
        let d = UUID()
        var selection = NoteSelection()
        selection.selectRange(from: b, to: d, in: [a, b, c, d])
        XCTAssertEqual(selection.ids, [b, c, d])
        XCTAssertTrue(selection.isActive)
        selection.selectRange(from: d, to: a, in: [a, b, c, d])
        XCTAssertEqual(selection.count, 4)
        selection.selectRange(from: a, to: UUID(), in: [a, b, c, d])
        XCTAssertEqual(selection.count, 4, "an unknown note changes nothing")
    }

    func testEndForgetsTicks() {
        var selection = NoteSelection()
        selection.begin()
        selection.toggle(a)
        selection.end()
        XCTAssertFalse(selection.isActive)
        XCTAssertTrue(selection.isEmpty)
    }

    func testPruneDropsNotesThatAreGone() {
        var selection = NoteSelection()
        selection.begin()
        selection.toggleAll([a, b, c])
        selection.prune(keeping: [a, c])
        XCTAssertEqual(selection.ids, [a, c])
    }

    func testPickedKeepsDisplayOrder() {
        var selection = NoteSelection()
        selection.begin()
        selection.toggle(c)
        selection.toggle(a)
        XCTAssertEqual(selection.picked(from: [a, b, c], id: { $0 }), [a, c])
    }

    func testDeleteQuestion() {
        var selection = NoteSelection()
        selection.begin()
        selection.toggle(a)
        XCTAssertEqual(selection.deleteQuestion, "Delete this note?")
        selection.toggle(b)
        XCTAssertEqual(selection.deleteQuestion, "Delete 2 notes?")
    }
}

@MainActor
final class BulkNoteActionTests: XCTestCase {
    private var container: ModelContainer!
    private var directory: URL!
    private var files: AudioFileStore!

    override func setUp() async throws {
        container = try MurmurSchema.makeContainer(inMemory: true)
        directory = FileManager.default.temporaryDirectory.appendingPathComponent("murmur-bulk-\(UUID().uuidString)")
        files = AudioFileStore(directory: directory)
        try files.ensureDirectory()
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        container = nil
    }

    private func note(_ title: String, audio: String? = nil, text: String = "Hello there.", start: Double = 0) -> Note {
        let note = Note(title: title, duration: 300, audioFileName: audio, status: .ready)
        note.segments = [TranscriptSegment(start: start, end: start + 2, text: text)]
        container.mainContext.insert(note)
        return note
    }

    func testDeleteSeveralNotesRemovesTheirAudio() throws {
        let store = LibraryStore(context: container.mainContext, files: files)
        let first = note("One", audio: "one.caf")
        let second = note("Two", audio: "two.caf")
        let kept = note("Three", audio: "three.caf")
        for name in ["one.caf", "two.caf", "three.caf"] {
            try Data([1]).write(to: files.url(for: name))
        }
        store.delete([first, second])
        let left = try container.mainContext.fetch(FetchDescriptor<Note>())
        XCTAssertEqual(left.map(\.title), [kept.title])
        XCTAssertFalse(files.exists("one.caf"))
        XCTAssertFalse(files.exists("two.caf"))
        XCTAssertTrue(files.exists("three.caf"))
    }

    func testOneTextFilePerReadyNote() throws {
        let temp = directory.appendingPathComponent("export")
        let service = ExportService(files: files, tempDirectory: temp)
        let ready = note("Standup")
        let other = note("Retro")
        let queued = note("Waiting")
        queued.status = .queued
        let urls = try service.prepareTextFiles(notes: [ready, other, queued])
        XCTAssertEqual(urls.map(\.lastPathComponent), ["Standup.txt", "Retro.txt"])
        for url in urls { XCTAssertTrue(FileManager.default.fileExists(atPath: url.path)) }
        XCTAssertEqual(Set(urls.map { $0.deletingLastPathComponent() }).count, 2, "each file has its own folder")
    }

    func testAnyLockedOnlyMattersForFreeUsers() {
        let short = note("Short")
        let long = note("Long", start: 200)
        XCTAssertFalse(FreeTier.anyLocked([short], isPro: false))
        XCTAssertTrue(FreeTier.anyLocked([short, long], isPro: false))
        XCTAssertFalse(FreeTier.anyLocked([short, long], isPro: true))
    }
}
