import UIKit
import MurmurCore

/// Keeps transcription going as long as iOS allows: the screen stays awake while the queue works,
/// and the app asks for extra background time when the person leaves. When that time is used up
/// the current note is put back in the queue (see `TranscriptionQueue.cancel`) and it resumes the
/// next time Murmur comes to the front.
///
/// iOS grants only a short extra window (about 30 seconds), so a long file still needs the app open.
@MainActor
final class BackgroundTime {
    private var taskID = UIBackgroundTaskIdentifier.invalid
    private weak var queue: TranscriptionQueue?

    init(queue: TranscriptionQueue) {
        self.queue = queue
    }

    func setBusy(_ busy: Bool) {
        UIApplication.shared.isIdleTimerDisabled = busy
        if busy {
            guard taskID == .invalid else { return }
            taskID = UIApplication.shared.beginBackgroundTask(withName: "Murmur transcription") { [weak self] in
                // iOS calls this on the main thread, and the task must be ended before it returns.
                MainActor.assumeIsolated { self?.expired() }
            }
        } else {
            end()
        }
    }

    private func expired() {
        queue?.cancel()
        end()
    }

    private func end() {
        guard taskID != .invalid else { return }
        UIApplication.shared.endBackgroundTask(taskID)
        taskID = .invalid
    }
}
