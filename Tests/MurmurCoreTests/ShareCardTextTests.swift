import XCTest
@testable import MurmurCore

final class ShareCardTextTests: XCTestCase {
    func testQuoteJoinsLinesAndTrimsSpaces() {
        XCTAssertEqual(ShareCardText.quote("  Hello\n  there,   world.  "), "Hello there, world.")
    }

    func testShortQuoteIsKeptWhole() {
        let text = String(repeating: "a", count: ShareCardText.maxQuoteLength)
        XCTAssertEqual(ShareCardText.quote(text), text)
    }

    func testLongQuoteIsCutAtAWordWithAnEllipsis() {
        let words = Array(repeating: "wonderful", count: 60).joined(separator: " ")
        let quote = ShareCardText.quote(words)
        XCTAssertTrue(quote.hasSuffix("…"))
        XCTAssertLessThanOrEqual(quote.count, ShareCardText.maxQuoteLength + 1)
        XCTAssertTrue(quote.dropLast().split(separator: " ").allSatisfy { $0 == "wonderful" })
    }

    func testPunctuationBeforeTheEllipsisIsDropped() {
        let text = String(repeating: "word ", count: 47) + "end, and more words after that point"
        XCTAssertFalse(ShareCardText.quote(text).dropLast().hasSuffix(","))
    }

    func testSizeClassGetsSmallerAsTheQuoteGrows() {
        XCTAssertEqual(ShareCardText.sizeClass(for: String(repeating: "a", count: 40)), .large)
        XCTAssertEqual(ShareCardText.sizeClass(for: String(repeating: "a", count: 120)), .medium)
        XCTAssertEqual(ShareCardText.sizeClass(for: String(repeating: "a", count: 220)), .small)
    }

    func testBylineWithAndWithoutSpeaker() {
        XCTAssertEqual(ShareCardText.byline(speaker: "Ana", timestamp: 161), "Ana · 02:41")
        XCTAssertEqual(ShareCardText.byline(speaker: nil, timestamp: 161), "02:41")
        XCTAssertEqual(ShareCardText.byline(speaker: "  ", timestamp: 161), "02:41")
    }

    func testFileNameIsSafe() {
        XCTAssertEqual(ShareCardText.fileName(forTitle: "Weekly sync"), "Weekly sync quote.png")
        XCTAssertEqual(ShareCardText.fileName(forTitle: "a/b:c?d"), "a b c d quote.png")
        XCTAssertEqual(ShareCardText.fileName(forTitle: "   "), "Murmur quote.png")
    }
}
