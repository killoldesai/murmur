import UIKit
import MurmurCore

/// Keeps transcription going as long as iOS allows: the screen stays awake while the queue works,
/// and the app asks for extra background time when the person leaves. When that time is used up
/// the current note is put back in the queue (see `TranscriptionQueue.cancel`) and it resumes the
/// next time Murmur comes to the front.
///
/// iOS grants only a short extra window (about 30 seconds). On iOS 26 and later a continued
/// processing task (`ContinuedTranscription`) keeps a long file going after the person leaves;
/// on older versions a long file still needs the app open.
@MainActor
final class BackgroundTime {
    private var taskID = UIBackgroundTaskIdentifier.invalid
    private weak var queue: TranscriptionQueue?
    /// A `ContinuedTranscription` on iOS 26 and later (kept as `AnyObject` so this class needs no availability).
    private var continuedStorage: AnyObject?

    init(queue: TranscriptionQueue) {
        self.queue = queue
        if #available(iOS 26.0, *) {
            let continued = ContinuedTranscription(queue: queue)
            continued.register()
            continuedStorage = continued
        }
    }

    private var continuedIsRunning: Bool {
        if #available(iOS 26.0, *) {
            return (continuedStorage as? ContinuedTranscription)?.isRunning ?? false
        }
        return false
    }

    func setBusy(_ busy: Bool) {
        UIApplication.shared.isIdleTimerDisabled = busy
        if #available(iOS 26.0, *), let continued = continuedStorage as? ContinuedTranscription {
            if busy { continued.queueBecameBusy() } else { continued.queueBecameIdle() }
        }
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
        // With a continued processing task running, iOS keeps the app alive: only give back this
        // short-window task and let the queue carry on.
        if !continuedIsRunning { queue?.cancel() }
        end()
    }

    private func end() {
        guard taskID != .invalid else { return }
        UIApplication.shared.endBackgroundTask(taskID)
        taskID = .invalid
    }
}
