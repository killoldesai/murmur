import XCTest
@testable import MurmurCore

final class SpeakerAssignerTests: XCTestCase {
    private func seg(_ start: Double, _ end: Double, _ text: String = "x") -> TranscriptSegment {
        TranscriptSegment(start: start, end: end, text: text)
    }

    func testEachSegmentGetsTheSpeakerWhoTalksLongest() {
        let segments = [seg(0, 10), seg(10, 20)]
        let turns = [
            SpeakerTurn(start: 0, end: 8, speaker: 4),
            SpeakerTurn(start: 8, end: 10, speaker: 9),
            SpeakerTurn(start: 10, end: 20, speaker: 9),
        ]
        let result = SpeakerAssigner.assign(segments, turns: turns)
        XCTAssertEqual(result.map(\.speakerIndex), [0, 1])
    }

    func testSpeakersAreNumberedInOrderOfFirstSpeech() {
        let segments = [seg(0, 5), seg(5, 10), seg(10, 15)]
        let turns = [
            SpeakerTurn(start: 0, end: 5, speaker: 2),
            SpeakerTurn(start: 5, end: 10, speaker: 0),
            SpeakerTurn(start: 10, end: 15, speaker: 2),
        ]
        XCTAssertEqual(SpeakerAssigner.assign(segments, turns: turns).map(\.speakerIndex), [0, 1, 0])
    }

    func testOneVoiceLeavesEverythingUnlabelled() {
        let segments = [seg(0, 5), seg(5, 10)]
        let turns = [SpeakerTurn(start: 0, end: 10, speaker: 0)]
        XCTAssertEqual(SpeakerAssigner.assign(segments, turns: turns), segments)
    }

    func testNoTurnsReturnsTheSegmentsUnchanged() {
        let segments = [seg(0, 5)]
        XCTAssertEqual(SpeakerAssigner.assign(segments, turns: []), segments)
    }

    func testSegmentJustOutsideATurnTakesTheNearestOne() {
        let segments = [seg(0, 5), seg(6, 8), seg(20, 25)]
        let turns = [
            SpeakerTurn(start: 0, end: 5, speaker: 0),
            SpeakerTurn(start: 8.5, end: 12, speaker: 1),
        ]
        let result = SpeakerAssigner.assign(segments, turns: turns)
        XCTAssertEqual(result[0].speakerIndex, 0)
        XCTAssertEqual(result[1].speakerIndex, 1)   // 0.5 s from the second turn
        XCTAssertNil(result[2].speakerIndex)        // far from every turn
    }

    func testTextAndTimesAreNotChanged() {
        let segments = [seg(0, 5, "Hello."), seg(5, 10, "Hi.")]
        let turns = [SpeakerTurn(start: 0, end: 5, speaker: 0), SpeakerTurn(start: 5, end: 10, speaker: 1)]
        let result = SpeakerAssigner.assign(segments, turns: turns)
        XCTAssertEqual(result.map(\.text), ["Hello.", "Hi."])
        XCTAssertEqual(result.map(\.start), [0, 5])
        XCTAssertEqual(result.map(\.id), segments.map(\.id))
    }
}

final class ReviewPromptTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite: String!

    override func setUp() {
        suite = "murmur-review-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    func testNeverOnTheFirstTranscript() {
        XCTAssertFalse(ReviewPrompt.transcriptOpened(defaults: defaults))
    }

    func testAsksOnTheSecondThenWaitsMonths() {
        let start = Date()
        XCTAssertFalse(ReviewPrompt.transcriptOpened(now: start, defaults: defaults))
        XCTAssertTrue(ReviewPrompt.transcriptOpened(now: start, defaults: defaults))
        XCTAssertFalse(ReviewPrompt.transcriptOpened(now: start.addingTimeInterval(60 * 86_400), defaults: defaults))
        XCTAssertTrue(ReviewPrompt.transcriptOpened(now: start.addingTimeInterval(121 * 86_400), defaults: defaults))
    }

    func testManageSubscriptionsLinkPointsToApple() {
        XCTAssertEqual(LegalLinks.manageSubscriptions.host, "apps.apple.com")
    }
}

@MainActor
final class DetectSpeakersSettingTests: XCTestCase {
    func testDefaultsToOffAndPersists() {
        let suite = "murmur-spk-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = AppSettings(defaults: defaults)
        XCTAssertFalse(first.detectSpeakers)
        first.setDetectSpeakers(true)
        XCTAssertTrue(AppSettings(defaults: defaults).detectSpeakers)
    }
}
