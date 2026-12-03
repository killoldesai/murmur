import UIKit
import BackgroundTasks
import MurmurCore

/// Lets a long transcription keep going after the person leaves the app (iOS 26 and later).
///
/// iOS shows the work as a live item with a progress bar and keeps the app running until it is
/// done or the person stops it. Older iOS versions only get the short extra window from
/// `BackgroundTime`. Needs a real device: the simulator does not run continued processing tasks.
@available(iOS 26.0, *)
@MainActor
final class ContinuedTranscription {
    /// Also listed under `BGTaskSchedulerPermittedIdentifiers` in `project.yml`.
    static let identifier = "com.appyzone.murmur.transcribe"
    private static var registered = false

    private weak var queue: TranscriptionQueue?
    private var task: BGContinuedProcessingTask?
    private var progressLoop: Task<Void, Never>?
    /// True for the one instance that registered the launch handler; only it may submit requests.
    private var owns = false
    /// The queue is working right now.
    private var wanted = false
    private var submitted = false

    init(queue: TranscriptionQueue) {
        self.queue = queue
    }

    /// True while iOS is running the task, so `BackgroundTime` does not stop the queue at the end
    /// of its short window.
    var isRunning: Bool { task != nil }

    /// Must be called before the app finishes launching (iOS stops the app otherwise).
    func register() {
        guard !Self.registered else { return }
        Self.registered = true
        owns = true
        let owner = UncheckedBox(self)
        _ = BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.identifier, using: nil) { bgTask in
            let box = UncheckedBox(bgTask)
            Task { @MainActor in owner.value.begin(box.value) }
        }
    }

    func queueBecameBusy() {
        wanted = true
        guard owns, task == nil, !submitted else { return }
        let request = BGContinuedProcessingTaskRequest(
            identifier: Self.identifier,
            title: "Transcribing with Murmur",
            subtitle: "Getting started"
        )
        do {
            try BGTaskScheduler.shared.submit(request)
            submitted = true
        } catch {
            // iOS refused (for example the app is not in front). The short background window still applies.
            submitted = false
        }
    }

    func queueBecameIdle() {
        wanted = false
        if submitted, task == nil {
            BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.identifier)
        }
        submitted = false
        finish(success: true)
    }

    // MARK: - iOS callbacks

    private func begin(_ bgTask: BGTask) {
        guard let task = bgTask as? BGContinuedProcessingTask else {
            bgTask.setTaskCompleted(success: false)
            return
        }
        guard wanted else {
            // The queue finished before iOS got to start the task.
            submitted = false
            task.setTaskCompleted(success: true)
            return
        }
        self.task = task
        task.progress.totalUnitCount = 100
        task.expirationHandler = { [weak self] in
            Task { @MainActor in self?.expired() }
        }
        progressLoop = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.refresh()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    /// iOS ran out of patience or the person stopped it: the note goes back in the queue and
    /// carries on the next time Murmur is opened.
    private func expired() {
        queue?.cancel()
        finish(success: false)
    }

    private func refresh() {
        guard let task, let queue else { return }
        task.progress.completedUnitCount = Int64((queue.fraction * 100).rounded())
        task.updateTitle("Transcribing with Murmur", subtitle: ETAEstimator.text(for: queue.etaSeconds))
    }

    private func finish(success: Bool) {
        progressLoop?.cancel()
        progressLoop = nil
        guard let task else { return }
        self.task = nil
        submitted = false
        task.setTaskCompleted(success: success)
    }
}

/// Carries a value that is not `Sendable` into a closure iOS calls on its own queue. The value is
/// only used on the main actor afterwards.
private struct UncheckedBox<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
}
