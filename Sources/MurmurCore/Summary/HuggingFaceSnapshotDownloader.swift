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
            let delegate = ProgressDelegate { written in
                onProgress(min(1, (Double(base) + Double(written)) / total))
            }
            let (temporary, response) = try await session.download(from: url, delegate: delegate)
            try Self.check(response)
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: temporary, to: destination)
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

/// Reports the bytes received so far for one file.
private final class ProgressDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let onWritten: @Sendable (Int64) -> Void

    init(_ onWritten: @escaping @Sendable (Int64) -> Void) {
        self.onWritten = onWritten
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        onWritten(totalBytesWritten)
    }

    // The async `download` API returns the file itself; this callback is required by the protocol.
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
}
