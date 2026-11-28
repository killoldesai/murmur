import XCTest
@testable import MurmurCore

final class PendingActionTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        suite = "murmur-pending-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testPostedActionIsTakenOnce() {
        let now = Date()
        PendingAction.post(.startRecording, now: now, defaults: defaults)
        XCTAssertEqual(PendingAction.take(now: now, defaults: defaults), .startRecording)
        XCTAssertNil(PendingAction.take(now: now, defaults: defaults))
    }

    func testNothingWaitingReturnsNil() {
        XCTAssertNil(PendingAction.take(defaults: defaults))
    }

    func testStaleActionIsIgnoredAndCleared() {
        let posted = Date()
        PendingAction.post(.startRecording, now: posted, defaults: defaults)
        let later = posted.addingTimeInterval(PendingAction.maxAge + 1)
        XCTAssertNil(PendingAction.take(now: later, defaults: defaults))
        XCTAssertNil(PendingAction.take(now: posted, defaults: defaults))
    }
}

final class LatestTranscriptTests: XCTestCase {
    private func note(_ title: String, age: TimeInterval, status: NoteStatus = .ready, segments: [TranscriptSegment]) -> Note {
        let note = Note(title: title, createdAt: Date(timeIntervalSinceNow: -age), status: status)
        note.segments = segments
        note.transcript = segments.map(\.text).joined(separator: "\n")
        return note
    }

    private let long = [
        TranscriptSegment(start: 0, end: 60, text: "First minute."),
        TranscriptSegment(start: 130, end: 190, text: "Third minute."),
    ]

    func testPicksNewestReadyNote() {
        let old = note("old", age: 100, segments: [TranscriptSegment(start: 0, end: 5, text: "Old.")])
        let new = note("new", age: 10, segments: [TranscriptSegment(start: 0, end: 5, text: "New.")])
        let queued = note("queued", age: 1, status: .queued, segments: [])
        XCTAssertEqual(LatestTranscript.text(from: [old, new, queued], isPro: true), "New.")
    }

    func testFreeUsersGetOnlyTheFirstTwoMinutes() {
        let n = note("n", age: 5, segments: long)
        XCTAssertEqual(LatestTranscript.text(from: [n], isPro: false), "First minute.")
        XCTAssertEqual(LatestTranscript.text(from: [n], isPro: true), "First minute.\nThird minute.")
    }

    func testNoReadyNotesGivesNil() {
        XCTAssertNil(LatestTranscript.text(from: [], isPro: true))
        let queued = note("q", age: 1, status: .queued, segments: [])
        XCTAssertNil(LatestTranscript.text(from: [queued], isPro: true))
    }
}
