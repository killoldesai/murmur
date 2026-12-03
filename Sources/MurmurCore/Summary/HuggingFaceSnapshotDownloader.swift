import Foundation

public enum SummaryModelDownloadError: LocalizedError, Equatable {
    case noFiles
    case badResponse(Int)
    case incompleteFile(String)

    public var errorDescription: String? {
        switch self {
        case .noFiles: "The model files could not be found."
        case .badResponse(let code): "The server answered with error \(code)."
        case .incompleteFile(let name): "\(name) arrived incomplete."
        }
    }
}

/// Downloads a model's files from Hugging Face with plain `URLSession`, so no extra package is
/// needed. The host sees an IP address and the model name, nothing else.
public struct HuggingFaceSnapshotDownloader: SummaryModelDownloader {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    struct Entry: Decodable, Equatable {
        let type: String
        let path: String
        let size: Int64?
    }

    /// The files to fetch from a repository listing (`/api/models/<id>/tree/main`).
    static func files(from data: Data) throws -> [(path: String, size: Int64)] {
        let entries = try JSONDecoder().decode([Entry].self, from: data)
        return entries.compactMap { entry in
            guard entry.type == "file", SummaryModel.wantsFile(entry.path), let size = entry.size else { return nil }
            return (entry.path, size)
        }
    }

    public func download(
        _ model: SummaryModel,
        into folder: URL,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws {
        guard let listURL = URL(string: "https://huggingface.co/api/models/\(model.id)/tree/main") else {
            throw SummaryModelDownloadError.noFiles
        }
        let (listing, listResponse) = try await session.data(from: listURL)
        try Self.check(listResponse)
        let files = try Self.files(from: listing)
        guard !files.isEmpty else { throw SummaryModelDownloadError.noFiles }

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let total = Double(max(1, files.reduce(Int64(0)) { $0 + $1.size }))
        var finished: Int64 = 0

        for file in files {
            try Task.checkCancellation()
            let destination = folder.appendingPathComponent(file.path)
            if Self.fileSize(at: destination) == file.size {
                finished += file.size
                onProgress(min(1, Double(finished) / total))
                continue
            }
            guard let url = URL(string: "https://huggingface.co/\(model.id)/resolve/main/\(file.path)") else { continue }
            let base = finished
            // Bytes already received stay in a ".part" file, so a download cut off by a call, a
            // lost connection or a quit continues from there instead of starting the file again.
            let part = destination.appendingPathExtension("part")
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            var have = Self.fileSize(at: part) ?? 0
            if have > file.size {
                try? FileManager.default.removeItem(at: part)
                have = 0
            }
            if have < file.size {
                try await PartDownload.run(
                    url: url, part: part, offset: have, configuration: session.configuration
                ) { written in
                    onProgress(min(1, (Double(base) + Double(written)) / total))
                }
            }
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: part, to: destination)
            guard Self.fileSize(at: destination) == file.size else {
                try? FileManager.default.removeItem(at: destination)
                throw SummaryModelDownloadError.incompleteFile(file.path)
            }
            finished += file.size
        }
        onProgress(1)
    }

    private static func check(_ response: URLResponse) throws {
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw SummaryModelDownloadError.badResponse(http.statusCode)
        }
    }

    private static func fileSize(at url: URL) -> Int64? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
        return (attributes[.size] as? NSNumber)?.int64Value
    }
}

/// Fetches one file into a ".part" file and continues from `offset` with a Range request. When
/// the server ignores the range and sends the whole file, the part file starts over.
/// Cancelling keeps what arrived, so the next attempt resumes.
private final class PartDownload: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let part: URL
    private let offset: Int64
    private let onWritten: @Sendable (Int64) -> Void
    private var handle: FileHandle?
    private var written: Int64
    private var failure: Error?
    private var continuation: CheckedContinuation<Void, Error>?
    private var task: URLSessionDataTask?
    private var cancelled = false
    private let lock = NSLock()

    private init(part: URL, offset: Int64, onWritten: @escaping @Sendable (Int64) -> Void) {
        self.part = part
        self.offset = offset
        self.written = offset
        self.onWritten = onWritten
    }

    static func run(
        url: URL,
        part: URL,
        offset: Int64,
        configuration: URLSessionConfiguration,
        onWritten: @escaping @Sendable (Int64) -> Void
    ) async throws {
        let download = PartDownload(part: part, offset: offset, onWritten: onWritten)
        let session = URLSession(configuration: configuration, delegate: download, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: url)
        if offset > 0 { request.setValue("bytes=\(offset)-", forHTTPHeaderField: "Range") }
        try await download.start(request, in: session)
    }

    private func start(_ request: URLRequest, in session: URLSession) async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                lock.lock()
                self.continuation = continuation
                if cancelled {
                    lock.unlock()
                    continuation.resume(throwing: CancellationError())
                    return
                }
                let task = session.dataTask(with: request)
                self.task = task
                lock.unlock()
                task.resume()
            }
        } onCancel: {
            lock.lock()
            cancelled = true
            let task = self.task
            lock.unlock()
            task?.cancel()
        }
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        guard let http = response as? HTTPURLResponse else {
            failure = SummaryModelDownloadError.badResponse(0)
            completionHandler(.cancel)
            return
        }
        switch http.statusCode {
        case 206: written = offset
        case 200: written = 0
        default:
            failure = SummaryModelDownloadError.badResponse(http.statusCode)
            completionHandler(.cancel)
            return
        }
        do {
            if !FileManager.default.fileExists(atPath: part.path) {
                FileManager.default.createFile(atPath: part.path, contents: nil)
            }
            let handle = try FileHandle(forWritingTo: part)
            try handle.truncate(atOffset: UInt64(written))
            try handle.seekToEnd()
            self.handle = handle
            completionHandler(.allow)
        } catch {
            failure = error
            completionHandler(.cancel)
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        do {
            try handle?.write(contentsOf: data)
            written += Int64(data.count)
            onWritten(written)
        } catch {
            failure = error
            dataTask.cancel()
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        try? handle?.close()
        handle = nil
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        lock.unlock()
        if let failure {
            continuation?.resume(throwing: failure)
        } else if let error {
            continuation?.resume(throwing: error)
        } else {
            continuation?.resume()
        }
    }
}
