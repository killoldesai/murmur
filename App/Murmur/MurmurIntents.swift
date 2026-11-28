import AppIntents
import SwiftData
import MurmurCore

/// Lets the intents reach the running app's services. Set by `AppServices` at launch.
@MainActor
enum IntentBridge {
    static weak var services: AppServices?
}

enum MurmurIntentError: Error, CustomLocalizedStringResourceConvertible {
    case notReady
    case noTranscript

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notReady: "Murmur is not ready yet. Open the app once and try again."
        case .noTranscript: "There is no finished transcript yet."
        }
    }
}

/// "Start recording": opens Murmur on the record screen. Works from Shortcuts, Siri, Spotlight
/// and the iPhone Action button (Settings > Action Button > Shortcut).
struct StartRecordingIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Recording"
    static let description = IntentDescription("Opens Murmur and starts a new recording.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        PendingAction.post(.startRecording)
        return .result()
    }
}

/// "Get latest transcript": hands the text of the newest finished note to the next Shortcut
/// step, for example to append it to a note in another app. Free users get the same first
/// two minutes the app shows them.
struct LatestTranscriptIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Latest Transcript"
    static let description = IntentDescription("Returns the text of your most recent finished Murmur note.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        guard let services = IntentBridge.services else { throw MurmurIntentError.notReady }
        await services.entitlements.refreshEntitlements()
        let notes = (try? services.container.mainContext.fetch(FetchDescriptor<Note>())) ?? []
        guard let text = LatestTranscript.text(from: notes, isPro: services.entitlements.isPro) else {
            throw MurmurIntentError.noTranscript
        }
        return .result(value: text)
    }
}

/// Puts the actions in Shortcuts, Spotlight and Siri without any setup.
struct MurmurShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartRecordingIntent(),
            phrases: ["Start recording in \(.applicationName)", "Record with \(.applicationName)"],
            shortTitle: "Start Recording",
            systemImageName: "mic.fill"
        )
        AppShortcut(
            intent: LatestTranscriptIntent(),
            phrases: ["Get my latest transcript from \(.applicationName)"],
            shortTitle: "Latest Transcript",
            systemImageName: "text.alignleft"
        )
    }
}
