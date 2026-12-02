import Foundation
import Observation

public struct OnboardingPage: Equatable, Sendable {
    public let title: String
    public let body: String
    /// SF Symbol for the illustration.
    public let symbol: String

    /// The same page worded for one line and another device, e.g. "Your words stay on your iPad".
    public func worded(forDevice device: String) -> OnboardingPage {
        OnboardingPage(
            title: title.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "iPhone", with: device),
            body: body.replacingOccurrences(of: "iPhone", with: device),
            symbol: symbol
        )
    }
}

/// Three feature pages, then the language choice, then the microphone explanation.
@MainActor
@Observable
public final class OnboardingController {
    public static let pages: [OnboardingPage] = [
        OnboardingPage(title: "Your words stay\non your iPhone",
                       body: "Every recording is transcribed on-device. No servers, no accounts, nothing uploaded.",
                       symbol: "lock.fill"),
        OnboardingPage(title: "Works with\nno internet",
                       body: "Record and transcribe anywhere, in 100+ languages. Wi‑Fi is only needed once, to download the speech model.",
                       symbol: "wifi.slash"),
        OnboardingPage(title: "Summaries and\naction items",
                       body: "Label who said what, then get a summary and action items. All generated on your device.",
                       symbol: "text.badge.checkmark")
    ]

    /// 0 to 2 are feature pages; `pages.count` is the language step, then the microphone step.
    public private(set) var index: Int
    /// What the person picked on the language step. Starts as the device language.
    public var language: TranscriptionLanguage
    public let suggestedLanguage: TranscriptionLanguage

    public static var languageStepIndex: Int { pages.count }
    public static var microphoneStepIndex: Int { pages.count + 1 }

    public init(startAt index: Int = 0, suggestedLanguage: TranscriptionLanguage = .suggested()) {
        self.index = min(max(index, 0), Self.microphoneStepIndex)
        self.language = suggestedLanguage
        self.suggestedLanguage = suggestedLanguage
    }

    public var isLanguageStep: Bool { index == Self.languageStepIndex }
    public var isMicrophoneStep: Bool { index >= Self.microphoneStepIndex }
    public var page: OnboardingPage? { index < Self.pages.count ? Self.pages[index] : nil }
    /// The choices on the language step, the device language first.
    public var languageChoices: [TranscriptionLanguage] { TranscriptionLanguage.ordered(suggested: suggestedLanguage) }
    /// Number of dots under the feature pages.
    public var pageCount: Int { Self.pages.count }

    public func next() {
        if index < Self.microphoneStepIndex { index += 1 }
    }

    /// Tapping a card on the iPad jumps to that page. Ignored outside the feature pages.
    public func select(_ page: Int) {
        guard Self.pages.indices.contains(page) else { return }
        index = page
    }

    /// Skip jumps past the feature pages. The language and microphone steps still have to be shown.
    public func skip() {
        index = Self.languageStepIndex
    }
}
