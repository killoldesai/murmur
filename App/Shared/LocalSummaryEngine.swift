import Foundation
import MLXLLM
import MLXLMCommon
import Tokenizers
import MurmurCore

/// Summaries for devices without Apple Intelligence: a small open model run on the device with MLX.
/// It is downloaded once by the person (see `SummaryModelManager`) and never talks to a server.
enum LocalSummary {
    /// What `OnDeviceSummaryService` uses when Apple's model is not available.
    static func option(location: SummaryModelLocation) -> LocalSummaryOption {
        LocalSummaryOption(location: location) { folder in MLXTextGenerator(folder: folder) }
    }
}

/// Reads and writes text with the downloaded model. One instance serves one summary (a long
/// transcript makes several requests), so the model is loaded once per summary and then freed.
struct MLXTextGenerator: TextGenerator {
    let folder: URL
    private let holder = ContainerHolder()

    init(folder: URL) {
        self.folder = folder
    }

    func generate(instructions: String, prompt: String) async throws -> String {
        let container = try await holder.container(for: folder)
        var parameters = GenerateParameters()
        parameters.maxTokens = 700
        // Low, so the format ("SUMMARY: … ACTION ITEMS: …") and the facts stay steady.
        parameters.temperature = 0.3
        // Qwen3 can "think" first; the summary only needs the answer.
        let session = ChatSession(
            container,
            instructions: instructions,
            generateParameters: parameters,
            additionalContext: ["enable_thinking": false]
        )
        return try await session.respond(to: prompt)
    }
}

private actor ContainerHolder {
    private var loaded: ModelContainer?

    func container(for folder: URL) async throws -> ModelContainer {
        if let loaded { return loaded }
        let container = try await LLMModelFactory.shared.loadContainer(
            from: folder,
            using: SummaryTokenizerLoader()
        )
        loaded = container
        return container
    }
}

// MARK: - Tokenizer

/// Loads the tokenizer files that came with the model.
private struct SummaryTokenizerLoader: MLXLMCommon.TokenizerLoader {
    func load(from directory: URL) async throws -> any MLXLMCommon.Tokenizer {
        let upstream = try await Tokenizers.AutoTokenizer.from(modelFolder: directory)
        return TokenizerBridge(upstream)
    }
}

/// Lets MLX use the swift-transformers tokenizer.
private struct TokenizerBridge: MLXLMCommon.Tokenizer {
    private let upstream: any Tokenizers.Tokenizer

    init(_ upstream: any Tokenizers.Tokenizer) {
        self.upstream = upstream
    }

    func encode(text: String, addSpecialTokens: Bool) -> [Int] {
        upstream.encode(text: text, addSpecialTokens: addSpecialTokens)
    }

    // swift-transformers calls the argument `tokens` where MLX calls it `tokenIds`.
    func decode(tokenIds: [Int], skipSpecialTokens: Bool) -> String {
        upstream.decode(tokens: tokenIds, skipSpecialTokens: skipSpecialTokens)
    }

    func convertTokenToId(_ token: String) -> Int? {
        upstream.convertTokenToId(token)
    }

    func convertIdToToken(_ id: Int) -> String? {
        upstream.convertIdToToken(id)
    }

    var bosToken: String? { upstream.bosToken }
    var eosToken: String? { upstream.eosToken }
    var unknownToken: String? { upstream.unknownToken }

    func applyChatTemplate(
        messages: [[String: any Sendable]],
        tools: [[String: any Sendable]]?,
        additionalContext: [String: any Sendable]?
    ) throws -> [Int] {
        do {
            return try upstream.applyChatTemplate(messages: messages, tools: tools, additionalContext: additionalContext)
        } catch Tokenizers.TokenizerError.missingChatTemplate {
            throw MLXLMCommon.TokenizerError.missingChatTemplate
        }
    }
}
