import XCTest
@testable import MurmurCore

private func makeLocation() -> SummaryModelLocation {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("murmur-summary-model-\(UUID().uuidString)", isDirectory: true)
    let defaults = UserDefaults(suiteName: "murmur-summary-model-\(UUID().uuidString)")!
    return SummaryModelLocation(baseDirectory: base, defaults: defaults)
}

private func seg(_ text: String, _ start: Double = 0) -> TranscriptSegment {
    TranscriptSegment(start: start, end: start + 1, text: text)
}

final class SummaryModelTests: XCTestCase {
    func testOnlyNeededFilesAreWanted() {
        XCTAssertTrue(SummaryModel.wantsFile("model.safetensors"))
        XCTAssertTrue(SummaryModel.wantsFile("model.safetensors.index.json"))
        XCTAssertTrue(SummaryModel.wantsFile("tokenizer.json"))
        XCTAssertTrue(SummaryModel.wantsFile("tokenizer_config.json"))
        XCTAssertTrue(SummaryModel.wantsFile("chat_template.jinja"))
        XCTAssertTrue(SummaryModel.wantsFile("merges.txt"))
        XCTAssertFalse(SummaryModel.wantsFile("README.md"))
        XCTAssertFalse(SummaryModel.wantsFile(".gitattributes"))
        XCTAssertFalse(SummaryModel.wantsFile("assets/picture.png"))
        XCTAssertFalse(SummaryModel.wantsFile("nested/config.json"))
    }

    func testMemoryGate() {
        let model = SummaryModel.standard
        XCTAssertFalse(model.isSupported(physicalMemory: 2_000_000_000))
        XCTAssertTrue(model.isSupported(physicalMemory: 4_000_000_000))
        XCTAssertTrue(model.isSupported(physicalMemory: 8_000_000_000))
    }

    func testFolderNameHasNoSlash() {
        XCTAssertEqual(SummaryModel.standard.folderName, "mlx-community--Qwen3-1.7B-4bit")
    }

    func testRepositoryListingKeepsFilesWithSizes() throws {
        let json = """
        [
          {"type":"file","path":"config.json","size":900},
          {"type":"file","path":"model.safetensors","size":1000000},
          {"type":"file","path":"README.md","size":2000},
          {"type":"directory","path":"extras"},
          {"type":"file","path":"tokenizer.json","size":7000}
        ]
        """
        let files = try HuggingFaceSnapshotDownloader.files(from: Data(json.utf8))
        XCTAssertEqual(files.map(\.path), ["config.json", "model.safetensors", "tokenizer.json"])
        XCTAssertEqual(files.map(\.size), [900, 1_000_000, 7000])
    }

    func testBadListingThrows() {
        XCTAssertThrowsError(try HuggingFaceSnapshotDownloader.files(from: Data("{}".utf8)))
    }
}

final class ThinkingStripperTests: XCTestCase {
    func testPlainReplyIsUnchanged() {
        XCTAssertEqual(ThinkingStripper.strip("SUMMARY:\nHello."), "SUMMARY:\nHello.")
    }

    func testRemovesCompleteBlock() {
        XCTAssertEqual(ThinkingStripper.strip("<think>\n\n</think>\n\nSUMMARY:\nHi."), "SUMMARY:\nHi.")
        XCTAssertEqual(ThinkingStripper.strip("<think>pondering</think>Answer<think>more</think>."), "Answer.")
    }

    func testRemovesLeadingTextBeforeClosingTag() {
        XCTAssertEqual(ThinkingStripper.strip("I should list the points.</think>\nSUMMARY:\nHi."), "SUMMARY:\nHi.")
    }

    func testUnclosedBlockLeavesNothing() {
        XCTAssertEqual(ThinkingStripper.strip("<think>still thinking and ran out"), "")
    }

    func testCleaningGeneratorStripsAndRejectsEmpty() async throws {
        let ok = CleaningGenerator(FixedGenerator(reply: "<think></think>Done."))
        let text = try await ok.generate(instructions: "", prompt: "")
        XCTAssertEqual(text, "Done.")

        let empty = CleaningGenerator(FixedGenerator(reply: "<think>never ends"))
        do {
            _ = try await empty.generate(instructions: "", prompt: "")
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? SummaryError, .failed)
        }
    }
}

@MainActor
final class SummaryModelManagerTests: XCTestCase {
    private func waitWhileDownloading(_ manager: SummaryModelManager) async {
        for _ in 0..<200 where manager.isDownloading {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }

    func testStartsNotDownloaded() {
        let manager = SummaryModelManager(downloader: DemoSummaryModelDownloader(), location: makeLocation())
        XCTAssertEqual(manager.state, .notDownloaded)
    }

    func testDownloadFinishesAndSurvivesRelaunch() async {
        let location = makeLocation()
        let manager = SummaryModelManager(downloader: DemoSummaryModelDownloader(.finishes), location: location)
        manager.start()
        await waitWhileDownloading(manager)
        XCTAssertEqual(manager.state, .ready)
        XCTAssertNotNil(location.readyFolder(for: .standard))

        let again = SummaryModelManager(downloader: DemoSummaryModelDownloader(), location: location)
        XCTAssertEqual(again.state, .ready)
    }

    func testFailureShowsMessageAndCanBeDismissed() async {
        let manager = SummaryModelManager(downloader: DemoSummaryModelDownloader(.fails), location: makeLocation())
        manager.start()
        await waitWhileDownloading(manager)
        if case .failed(let message) = manager.state {
            XCTAssertTrue(message.contains("try again"))
        } else {
            XCTFail("expected failure, got \(manager.state)")
        }
        manager.dismissError()
        XCTAssertEqual(manager.state, .notDownloaded)
    }

    func testCancelReturnsToNotDownloaded() async {
        let manager = SummaryModelManager(downloader: DemoSummaryModelDownloader(.stopsHalfway), location: makeLocation())
        manager.start()
        XCTAssertTrue(manager.isDownloading)
        manager.cancel()
        XCTAssertEqual(manager.state, .notDownloaded)
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(manager.state, .notDownloaded, "a cancelled download must not change the state later")
    }

    func testMobileDataBlocksWhenWifiOnly() {
        let manager = SummaryModelManager(
            downloader: DemoSummaryModelDownloader(), location: makeLocation(),
            wifiOnly: { true }, isOnExpensiveNetwork: { true }
        )
        manager.start()
        if case .failed(let message) = manager.state {
            XCTAssertTrue(message.contains("Wi‑Fi"))
        } else {
            XCTFail("expected the Wi-Fi message")
        }
    }

    func testMobileDataAllowedWhenWifiOnlyIsOff() async {
        let manager = SummaryModelManager(
            downloader: DemoSummaryModelDownloader(), location: makeLocation(),
            wifiOnly: { false }, isOnExpensiveNetwork: { true }
        )
        manager.start()
        await waitWhileDownloading(manager)
        XCTAssertEqual(manager.state, .ready)
    }

    func testUnsupportedDeviceNeverStarts() {
        let manager = SummaryModelManager(
            downloader: DemoSummaryModelDownloader(), location: makeLocation(), physicalMemory: 2_000_000_000
        )
        XCTAssertFalse(manager.isSupported)
        manager.start()
        XCTAssertEqual(manager.state, .notDownloaded)
    }

    func testDeleteFreesTheModel() async {
        let location = makeLocation()
        let manager = SummaryModelManager(downloader: DemoSummaryModelDownloader(.finishes), location: location)
        manager.start()
        await waitWhileDownloading(manager)
        manager.delete()
        XCTAssertEqual(manager.state, .notDownloaded)
        XCTAssertNil(location.readyFolder(for: .standard))
    }
}

final class OnDeviceSummaryServiceFallbackTests: XCTestCase {
    private let reply = "SUMMARY:\nThey agreed to ship on Friday.\nACTION ITEMS:\n- none"

    private func service(_ location: SummaryModelLocation) -> OnDeviceSummaryService {
        OnDeviceSummaryService(local: LocalSummaryOption(location: location) { [reply] _ in FixedGenerator(reply: reply) })
    }

    func testOffersTheDownloadThenWorksOnceDownloaded() async throws {
        // On a machine that has Apple Intelligence the fallback is never used.
        try XCTSkipIf(OnDeviceSummaryService().availability == .available, "Apple Intelligence is available here")
        try XCTSkipUnless(SummaryModel.standard.isSupported(), "not enough memory on this machine")

        let location = makeLocation()
        let service = service(location)
        XCTAssertEqual(service.availability, .needsDownload)

        // Not downloaded yet: asking for a summary is an error, not a crash.
        do {
            _ = try await service.summarize(segments: [seg("We ship on Friday.")], speakerNames: [], template: .meeting) { _ in }
            XCTFail("expected an error")
        } catch {
            XCTAssertEqual(error as? SummaryError, .needsDownload)
        }

        try FileManager.default.createDirectory(at: location.folder(for: .standard), withIntermediateDirectories: true)
        location.markReady(.standard)
        XCTAssertEqual(service.availability, .available)

        let summary = try await service.summarize(segments: [seg("We ship on Friday.")], speakerNames: [], template: .meeting) { _ in }
        XCTAssertEqual(summary.text, "They agreed to ship on Friday.")
        XCTAssertEqual(summary.model, "Qwen3 1.7B")
        XCTAssertEqual(summary.sourceLine, "Generated on-device with Qwen3 1.7B")
    }

    func testWithoutAFallbackItStaysUnavailable() throws {
        let plain = OnDeviceSummaryService()
        try XCTSkipIf(plain.availability == .available, "Apple Intelligence is available here")
        if case .unavailable = plain.availability {} else { XCTFail("expected unavailable") }
    }

    func testOldSummariesStillSayAppleIntelligence() {
        let old = NoteSummary.decode("{\"actionItems\":[],\"generatedAt\":\"2026-01-01T00:00:00Z\",\"template\":\"meeting\",\"text\":\"Hi\"}")
        XCTAssertNil(old?.model)
        XCTAssertEqual(old?.sourceLine, "Generated on-device with Apple Intelligence")
    }
}

@MainActor
final class SummaryControllerModelTests: XCTestCase {
    func testNeedsDownloadIsAnErrorNotACrash() async {
        let controller = SummaryController(service: DemoSummaryService(availability: .needsDownload))
        let result = await controller.generate(segments: [seg("Hi.")], speakerNames: [])
        XCTAssertNil(result)
        XCTAssertEqual(controller.state, .failed(SummaryError.needsDownload.errorDescription!))
    }

    func testControllerExposesTheManager() {
        let manager = SummaryModelManager(downloader: DemoSummaryModelDownloader(), location: makeLocation())
        let controller = SummaryController(service: DemoSummaryService(availability: .needsDownload), models: manager)
        XCTAssertEqual(controller.availability, .needsDownload)
        XCTAssertTrue(controller.models === manager)
    }
}
