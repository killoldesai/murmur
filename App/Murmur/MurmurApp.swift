import SwiftUI
import SwiftData
import MurmurCore
import MurmurUI

@main
struct MurmurApp: App {
    private let container: ModelContainer
    private let services: AppServices

    init() {
        let opened: (container: ModelContainer, state: SyncState)
        do {
            opened = try MurmurSchema.openStore()
        } catch {
            fatalError("Could not create the Murmur data store: \(error)")
        }
        container = opened.container
        services = AppServices(container: opened.container, syncState: opened.state)
    }

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
                .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }
}

/// Chooses the first screen. Launch arguments exist so CI can screenshot specific screens:
///   `-screen gallery -gallerySection N`   component gallery scrolled to section N
///   `-screen recording` / `recordingPaused`   record screen with a fake microphone
///   `-screen modelDownload` / `modelDownloading` / `modelDone`   model download screen (fake downloader)
///   `-screen transcribing` / `transcribingDone`   transcribing screen with sample text
///   `-screen library` / `libraryEmpty`   library with demo notes / first-run state
///   `-screen folders` / `foldersNew` / `swipe` / `libraryWatch`   folders grid, new-folder sheet, swipe row, Watch banner
///   `-screen import` / `export`   import queue and export sheet (demo data)
///   `-screen noteWide`   iPad note with the summary panel
///   `-screen summaryDownload` / `summaryDownloading`   Summary tab on a device without Apple Intelligence
///   `-screen note` / `noteEdit`   note with playback running / edit transcript (demo data)
/// With no argument the app shows the normal home screen.
struct RootView: View {
    let services: AppServices

    var body: some View {
        switch UserDefaults.standard.string(forKey: "screen") {
        case "gallery":
            ComponentGallery(initialSection: UserDefaults.standard.integer(forKey: "gallerySection"))
        case "recording":
            DemoRecordingHost(startPaused: false)
        case "recordingPaused":
            DemoRecordingHost(startPaused: true)
        case "modelDownload":
            DemoModelDownloadHost(mode: .choosing)
        case "modelDownloading":
            DemoModelDownloadHost(mode: .downloading)
        case "modelDone":
            DemoModelDownloadHost(mode: .done)
        case "library":
            DemoLibraryHost(empty: false)
        case "libraryEmpty":
            DemoLibraryHost(empty: true)
        case "libraryWatch":
            DemoLibraryHost(empty: false, watchBanner: true)
        case "folders":
            DemoFoldersHost(newFolder: false)
        case "foldersNew":
            DemoFoldersHost(newFolder: true)
        case "swipe":
            DemoSwipeHost()
        case "import":
            DemoImportHost()
        case "export":
            DemoExportHost()
        case "note":
            DemoNoteHost(edit: false)
        case "paywall":
            DemoPaywallHost()
        case "noteLocked":
            DemoNoteHost(edit: false, locked: true)
        case "search":
            DemoSearchHost()
        case "dictionary":
            DemoDictionaryHost()
        case "findReplace":
            DemoFindReplaceHost()
        case "summary":
            DemoNoteHost(edit: false, summaryTab: true)
        case "summaryDownload":
            DemoNoteHost(edit: false, summaryTab: true, summaryDownload: .offer)
        case "summaryDownloading":
            DemoNoteHost(edit: false, summaryTab: true, summaryDownload: .downloading)
        case "noteWide":
            DemoNoteHost(edit: false, wide: true)
        case "noteEdit":
            DemoNoteHost(edit: true)
        case "transcribing":
            DemoTranscribingScreen(done: false)
        case "transcribingDone":
            DemoTranscribingScreen(done: true)
        case "splash":
            SplashScreen(onBegin: {})
        case "onboarding":
            OnboardingScreen(requestMicrophone: {}, onFinish: {})
        case "onboardingLanguage":
            OnboardingScreen(startAt: OnboardingController.languageStepIndex, requestMicrophone: {}, onFinish: {})
        case "onboardingMic":
            OnboardingScreen(startAt: OnboardingController.microphoneStepIndex, requestMicrophone: {}, onFinish: {})
        case "settings":
            DemoSettingsHost()
        case "shareCard":
            DemoShareCardHost()
        default:
            HomeGate(services: services)
        }
    }
}

/// The first launch shows onboarding; after that, the library.
struct HomeGate: View {
    let services: AppServices
    @State private var splashDone = false

    var body: some View {
        Group {
            if services.settings.hasCompletedOnboarding {
                LibraryScreen(deps: services.libraryDependencies)
            } else if !splashDone {
                SplashScreen { splashDone = true }
            } else {
                OnboardingScreen(
                    requestMicrophone: { await services.requestMicrophone() },
                    onFinish: { services.settings.completeOnboarding() },
                    onChooseLanguage: { services.settings.setLanguage($0) }
                )
            }
        }
        .task { services.startWatch() }
        .onChange(of: services.entitlements.isPro) { _, _ in services.publishPro() }
    }
}
