import XCTest
@testable import MurmurCore

private func seg(_ text: String, _ start: Double = 0) -> TranscriptSegment {
    TranscriptSegment(start: start, end: start + 2, text: text)
}

final class SpokenCommandsTextTests: XCTestCase {
    private func run(_ text: String) -> String { SpokenCommands.apply(to: text) }

    func testPunctuationWords() {
        XCTAssertEqual(run("Hello comma how are you question mark"), "Hello, how are you?")
        XCTAssertEqual(run("We are done period"), "We are done.")
        XCTAssertEqual(run("That is great exclamation mark"), "That is great!")
        XCTAssertEqual(run("That is great exclamation point"), "That is great!")
        XCTAssertEqual(run("Dear team colon"), "Dear team:")
        XCTAssertEqual(run("First semicolon second"), "First; second")
        XCTAssertEqual(run("First semi-colon second"), "First; second")
        XCTAssertEqual(run("It ended full stop"), "It ended.")
    }

    func testSentenceStartsWithACapitalAfterTerminalMarks() {
        XCTAssertEqual(run("That is done period next up is lunch"), "That is done. Next up is lunch")
        XCTAssertEqual(run("Is it ready question mark yes it is"), "Is it ready? Yes it is")
        // A comma does not capitalise.
        XCTAssertEqual(run("Well comma maybe"), "Well, maybe")
    }

    func testPunctuationWhisperAlreadyAddedAroundTheWordIsNotDoubled() {
        XCTAssertEqual(run("Hello comma, how are you period."), "Hello, how are you.")
        XCTAssertEqual(run("Hello, comma, how are you?"), "Hello, how are you?")
        XCTAssertEqual(run("Are you sure? Question mark."), "Are you sure?")
        XCTAssertEqual(run("Done. Period."), "Done.")
    }

    func testCaseDoesNotMatter() {
        XCTAssertEqual(run("Hello Comma world PERIOD"), "Hello, world.")
    }

    func testWordsInsideOtherWordsAreLeftAlone() {
        for text in ["The periodic table", "Two commas in a row", "The colonel arrived", "Semicolons are fine", "Periods and colons"] {
            XCTAssertEqual(run(text), text)
        }
    }

    func testTextWithoutCommandsIsReturnedExactly() {
        let odd = "  Spacing   stays ,as it  was .. "
        XCTAssertEqual(run(odd), odd)
        XCTAssertEqual(run(""), "")
    }

    func testNewLineAndNewParagraph() {
        XCTAssertEqual(run("First point new paragraph second point"), "First point\n\nSecond point")
        XCTAssertEqual(run("Line one new line line two"), "Line one\nLine two")
        XCTAssertEqual(run("Line one. New line. Line two"), "Line one.\nLine two")
        XCTAssertEqual(run("Thanks for coming, new paragraph, next topic"), "Thanks for coming\n\nNext topic")
    }

    func testQuotesAndParentheses() {
        XCTAssertEqual(run("He said open quote hello there close quote period"), "He said “hello there”.")
        XCTAssertEqual(run("See open parenthesis page two close parenthesis for more"), "See (page two) for more")
        XCTAssertEqual(run("Open quote yes close quote"), "“yes”")
    }

    func testSeveralCommandsInOneLine() {
        XCTAssertEqual(
            run("Dear Sam comma new paragraph thanks for the update period I will reply tomorrow period"),
            "Dear Sam,\n\nThanks for the update. I will reply tomorrow."
        )
    }

    func testOnlyEnglishIsSupported() {
        XCTAssertTrue(SpokenCommands.supports(language: "en"))
        XCTAssertTrue(SpokenCommands.supports(language: "EN"))
        XCTAssertTrue(SpokenCommands.supports(language: "en-US"))
        XCTAssertTrue(SpokenCommands.supports(language: nil))
        XCTAssertFalse(SpokenCommands.supports(language: "es"))
        XCTAssertFalse(SpokenCommands.supports(language: "de"))
        XCTAssertFalse(SpokenCommands.hint.isEmpty)
    }
}

final class SpokenCommandsSegmentTests: XCTestCase {
    func testUnchangedSegmentsAreUntouched() {
        let input = [seg("...and so on", 0), seg("Hello there.", 2)]
        XCTAssertEqual(SpokenCommands.apply(to: input), input)
    }

    func testPunctuationSpokenFirstMovesToThePreviousSegment() {
        let result = SpokenCommands.apply(to: [seg("Hello there", 0), seg("comma how are you", 2)])
        XCTAssertEqual(result.map(\.text), ["Hello there,", "how are you"])
    }

    func testTerminalMarkMovesAndCapitalises() {
        let result = SpokenCommands.apply(to: [seg("I am done", 0), seg("period next topic", 2)])
        XCTAssertEqual(result.map(\.text), ["I am done.", "Next topic"])
    }

    func testASegmentThatIsOnlyACommandIsDropped() {
        let result = SpokenCommands.apply(to: [seg("Are you there", 0), seg("question mark", 2), seg("Hello", 4)])
        XCTAssertEqual(result.map(\.text), ["Are you there?", "Hello"])
    }

    func testParagraphBetweenSegmentsMakesABlankLineWhenJoined() {
        let alone = SpokenCommands.apply(to: [seg("First point", 0), seg("new paragraph", 2), seg("Second point", 4)])
        XCTAssertEqual(alone.map(\.text), ["First point\n", "Second point"])
        XCTAssertEqual(alone.joinedText, "First point\n\nSecond point")

        let leading = SpokenCommands.apply(to: [seg("First point", 0), seg("New paragraph second point", 2)])
        XCTAssertEqual(leading.joinedText, "First point\n\nSecond point")

        let trailing = SpokenCommands.apply(to: [seg("First point new paragraph", 0), seg("Second point", 2)])
        XCTAssertEqual(trailing.joinedText, "First point\n\nSecond point")
    }

    func testNewLineBetweenSegmentsNeedsNothingExtra() {
        let result = SpokenCommands.apply(to: [seg("Line one", 0), seg("new line", 2), seg("Line two", 4)])
        XCTAssertEqual(result.joinedText, "Line one\nLine two")
    }

    func testTimesAndIDsAreKept() {
        let first = seg("Hello", 0)
        let second = seg("comma world", 2)
        let result = SpokenCommands.apply(to: [first, second])
        XCTAssertEqual(result.map(\.id), [first.id, second.id])
        XCTAssertEqual(result.map(\.start), [0, 2])
        XCTAssertEqual(result.map(\.end), [2, 4])
        XCTAssertEqual(result.map(\.speakerIndex), [nil, nil])
    }

    func testAllEmptyInputGivesNoSegments() {
        XCTAssertTrue(SpokenCommands.apply(to: []).isEmpty)
    }
}

@MainActor
final class SpokenCommandsSettingTests: XCTestCase {
    func testOffByDefaultAndPersisted() {
        let suite = "murmur-spoken-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let settings = AppSettings(defaults: defaults)
        XCTAssertFalse(settings.spokenCommands)
        settings.setSpokenCommands(true)
        XCTAssertTrue(settings.spokenCommands)
        XCTAssertTrue(AppSettings(defaults: defaults).spokenCommands)
        settings.setSpokenCommands(false)
        XCTAssertFalse(AppSettings(defaults: defaults).spokenCommands)
    }
}
