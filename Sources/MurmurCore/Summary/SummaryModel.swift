import Foundation

/// A language model Murmur can download to write summaries on devices without Apple Intelligence.
/// It runs on the device (MLX), so nothing is uploaded and there is no per-use cost.
public struct SummaryModel: Equatable, Sendable, Identifiable {
    /// The Hugging Face repository, such as "mlx-community/Qwen3-1.7B-4bit".
    public let id: String
    public let title: String
    /// Written for the person, such as "about 1 GB".
    public let sizeText: String
    public let minimumMemoryBytes: UInt64
    /// For Settings > About, where the model's licence asks for credit.
    public let credit: String

    public init(id: String, title: String, sizeText: String, minimumMemoryBytes: UInt64, credit: String) {
        self.id = id
        self.title = title
        self.sizeText = sizeText
        self.minimumMemoryBytes = minimumMemoryBytes
        self.credit = credit
    }

    /// Qwen3 1.7B, 4-bit. Apache 2.0 licence, so it can ship in a paid app. About 1 GB, and small
    /// enough for phones with 4 GB of memory.
    public static let standard = SummaryModel(
        id: "mlx-community/Qwen3-1.7B-4bit",
        title: "Qwen3 1.7B",
        sizeText: "about 1 GB",
        minimumMemoryBytes: 3_500_000_000,
        credit: "Qwen3 · Apache 2.0"
    )

    /// A folder-safe name: "mlx-community--Qwen3-1.7B-4bit".
    public var folderName: String { id.replacingOccurrences(of: "/", with: "--") }

    /// Phones with too little memory would be killed while running it, so they are not offered it.
    public func isSupported(physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Bool {
        physicalMemory >= minimumMemoryBytes
    }

    /// The files of the repository the app needs: weights, tokenizer, templates and settings.
    /// Readme files, images and other formats of the weights are skipped.
    public static func wantsFile(_ path: String) -> Bool {
        guard !path.contains("/"), !path.hasPrefix(".") else { return false }
        let lower = path.lowercased()
        return ["safetensors", "json", "jinja", "txt", "model", "tiktoken"].contains { lower.hasSuffix("." + $0) }
    }
}
