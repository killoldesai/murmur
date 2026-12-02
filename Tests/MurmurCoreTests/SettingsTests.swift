import XCTest
@testable import MurmurCore

@MainActor
final class AppSettingsTests: XCTestCase {
    private func defaults() -> UserDefaults {
        UserDefaults(suiteName: "murmur-settings-\(UUID().uuidString)")!
    }

    func testDefaults() {
        let settings = AppSettings(defaults: defaults())
        XCTAssertFalse(settings.deleteAudioAfterTranscribing)
        XCTAssertTrue(settings.hapticsEnabled)
        XCTAssertNil(settings.language)
        XCTAssertFalse(settings.hasCompletedOnboarding)
    }

    func testValuesPersist() {
        let store = defaults()
        let first = AppSettings(defaults: store)
        first.setDeleteAudioAfterTranscribing(true)
        first.setHapticsEnabled(false)
        first.setLanguage("fr")
        first.completeOnboarding()
        let second = AppSettings(defaults: store)
        XCTAssertTrue(second.deleteAudioAfterTranscribing)
        XCTAssertFalse(second.hapticsEnabled)
        XCTAssertEqual(second.language, "fr")
        XCTAssertTrue(second.hasCompletedOnboarding)
    }

    func testLanguageCanReturnToAutoDetect() {
        let store = defaults()
        let settings = AppSettings(defaults: store)
        settings.setLanguage("de")
        settings.setLanguage(nil)
        XCTAssertNil(AppSettings(defaults: store).language)
    }

    func testLanguageNames() {
        XCTAssertEqual(TranscriptionLanguage.name(for: nil), "Auto-detect")
        XCTAssertEqual(TranscriptionLanguage.name(for: "en"), "English")
        XCTAssertEqual(TranscriptionLanguage.name(for: "xx"), "Auto-detect")
        XCTAssertEqual(Set(TranscriptionLanguage.all.map(\.id)).count, TranscriptionLanguage.all.count)
    }
}

@MainActor
final class OnboardingControllerTests: XCTestCase {
    func testSelectJumpsToPageAndIgnoresOutOfRange() {
        let controller = OnboardingController()
        controller.select(2)
        XCTAssertEqual(controller.index, 2)
        controller.select(9)
        controller.select(-1)
        XCTAssertEqual(controller.index, 2)
    }

    func testPageCanBeWordedForIPad() {
        let page = OnboardingController.pages[0].worded(forDevice: "iPad")
        XCTAssertEqual(page.title, "Your words stay on your iPad")
        XCTAssertFalse(page.title.contains("\n"))
        XCTAssertEqual(page.symbol, OnboardingController.pages[0].symbol)
    }

    func testWalksThroughPagesThenMicrophone() {
        let controller = OnboardingController()
        XCTAssertEqual(controller.index, 0)
        XCTAssertNotNil(controller.page)
        controller.next(); controller.next()
        XCTAssertFalse(controller.isLanguageStep)
        XCTAssertFalse(controller.isMicrophoneStep)
        controller.next()
        XCTAssertTrue(controller.isLanguageStep, "the language is asked before the microphone")
        XCTAssertFalse(controller.isMicrophoneStep)
        XCTAssertNil(controller.page)
        controller.next()
        XCTAssertTrue(controller.isMicrophoneStep)
        XCTAssertFalse(controller.isLanguageStep)
        controller.next()
        XCTAssertEqual(controller.index, OnboardingController.microphoneStepIndex)
    }

    func testSkipStillShowsLanguageThenMicrophone() {
        let controller = OnboardingController()
        controller.skip()
        XCTAssertTrue(controller.isLanguageStep)
        controller.next()
        XCTAssertTrue(controller.isMicrophoneStep)
    }

    func testLanguageStartsAsTheDeviceLanguage() {
        let german = TranscriptionLanguage.suggested(preferred: ["de-DE"])
        let controller = OnboardingController(suggestedLanguage: german)
        XCTAssertEqual(controller.language.code, "de")
        XCTAssertEqual(controller.languageChoices.first?.code, "de")
        controller.language = TranscriptionLanguage.all[0]
        XCTAssertNil(controller.language.code)
    }

    func testStartIndexIsClamped() {
        XCTAssertEqual(OnboardingController(startAt: 99).index, OnboardingController.microphoneStepIndex)
        XCTAssertEqual(OnboardingController(startAt: -3).index, 0)
    }

    func testPagesHaveCopy() {
        XCTAssertEqual(OnboardingController.pages.count, 3)
        for page in OnboardingController.pages {
            XCTAssertFalse(page.title.isEmpty)
            XCTAssertFalse(page.body.isEmpty)
        }
    }
}

final class LegalLinksTests: XCTestCase {
    func testLinksAreSecureAndDistinct() {
        let urls = [LegalLinks.home, LegalLinks.privacy, LegalLinks.terms]
        XCTAssertTrue(urls.allSatisfy { $0.scheme == "https" })
        XCTAssertEqual(Set(urls.map(\.absoluteString)).count, 3)
        XCTAssertTrue(LegalLinks.privacy.absoluteString.hasSuffix("/privacy/"))
        XCTAssertTrue(LegalLinks.terms.absoluteString.hasSuffix("/terms/"))
    }

    func testSubscriptionNoticeMentionsRenewalAndCancellation() {
        XCTAssertTrue(LegalLinks.subscriptionNotice.contains("renew automatically"))
        XCTAssertTrue(LegalLinks.subscriptionNotice.contains("cancel"))
    }
}

final class LanguageChoiceTests: XCTestCase {
    func testDeviceLanguageIsSuggested() {
        XCTAssertEqual(TranscriptionLanguage.suggested(preferred: ["en-US"]).code, "en")
        XCTAssertEqual(TranscriptionLanguage.suggested(preferred: ["pt-BR"]).code, "pt")
        XCTAssertEqual(TranscriptionLanguage.suggested(preferred: ["zh-Hans-CN"]).code, "zh")
        XCTAssertEqual(TranscriptionLanguage.suggested(preferred: ["es_MX"]).code, "es")
        XCTAssertEqual(TranscriptionLanguage.suggested(preferred: ["iw-IL"]).code, "he")
    }

    func testFirstSupportedPreferredLanguageWins() {
        // The first language is not supported; the second is.
        XCTAssertEqual(TranscriptionLanguage.suggested(preferred: ["xx-YY", "fr-CA"]).code, "fr")
    }

    func testUnsupportedOrMissingLanguageFallsBackToAutoDetect() {
        XCTAssertNil(TranscriptionLanguage.suggested(preferred: ["xx-YY"]).code)
        XCTAssertNil(TranscriptionLanguage.suggested(preferred: []).code)
    }

    func testOrderPutsDeviceLanguageFirstWithoutDuplicates() {
        let polish = TranscriptionLanguage.suggested(preferred: ["pl-PL"])
        let list = TranscriptionLanguage.ordered(suggested: polish)
        XCTAssertEqual(list.first?.code, "pl")
        XCTAssertEqual(list[1].code, nil, "auto-detect comes right after")
        XCTAssertEqual(list.count, TranscriptionLanguage.all.count)
        XCTAssertEqual(Set(list.map(\.id)).count, list.count)
    }

    func testAutoDetectKeepsTheDefaultOrder() {
        let list = TranscriptionLanguage.ordered(suggested: TranscriptionLanguage.all[0])
        XCTAssertEqual(list, TranscriptionLanguage.all)
    }

    func testManyWhisperLanguagesAreOffered() {
        XCTAssertGreaterThanOrEqual(TranscriptionLanguage.all.count, 50)
        for code in ["pl", "tr", "sv", "uk", "th", "vi", "id", "he", "el"] {
            XCTAssertTrue(TranscriptionLanguage.all.contains { $0.code == code }, code)
        }
        XCTAssertFalse(TranscriptionLanguage.autoDetectHint.isEmpty)
    }
}
