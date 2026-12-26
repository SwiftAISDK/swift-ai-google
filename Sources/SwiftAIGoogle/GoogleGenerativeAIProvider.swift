import Foundation
import SwiftAIProvider
import SwiftAITransport
import SwiftAIProviderUtilities


public final class GoogleGenerativeAIProvider: AIProvider, AIEvaluationProvider, AIDecisionProvider, AIExtractionProvider, AISpeechTranslationProvider, @unchecked Sendable {
    public let providerID: String
    public let supportedCapabilities: Set<ModelCapability> = [.language, .embedding, .image, .speech, .speechTranslation, .transcription, .video, .evaluation, .decision, .extraction]
    private let config: GoogleModelConfiguration

    public init(configuration settings: GoogleProviderSettings) throws {
        providerID = settings.name ?? "google.generative-ai"
        let names = ["GOOGLE_GENERATIVE_AI_API_KEY", "GOOGLE_API_KEY", "GEMINI_API_KEY"]
        let credential = settings.apiKeyProvider.map(AIAsyncCredential.init)
        guard let key = credential?.placeholder ?? settings.apiKey ?? environmentValue(names) else {
            throw AIError.missingAPIKey(provider: providerID, environmentVariables: names)
        }
        var headers = normalizeHeaders(settings.headers)
        headers["x-goog-api-key"] = headers["x-goog-api-key"] ?? key
        // Upstream appends the SDK user agent for every provider name.
        headers = withUserAgentSuffix(headers, "ai-sdk-google/4.0.149")
        let baseURL = withoutTrailingSlash(settings.baseURL ?? "https://generativelanguage.googleapis.com/v1beta")
        var configuration = GoogleModelConfiguration(
            http: AIProviderHTTPClient(providerID: providerID, headers: headers, transport: settings.transport, credentialResolver: credential,
                url: { _, path in try providerURL("\(baseURL)\(path)", queryParams: settings.queryParams) }),
            baseURL: baseURL, transformRequestBody: settings.transformRequestBody,
            batchResultMaxLineBytes: settings.batchResultDownloads?.maxLineBytes
        )
        configuration.webSocketTransport = settings.webSocketTransport
        config = configuration
    }

    /// Supplies routing and response policy for a hosting or compatibility adapter.
    public init(modelConfiguration: GoogleModelConfiguration) {
        providerID = modelConfiguration.providerID
        config = modelConfiguration
    }

    public func languageModel(_ modelID: String) throws -> any LanguageModel {
        GoogleBatchLanguageModel(modelID: modelID, config: config)
    }

    public func batchLanguageModel(_ modelID: String) -> any BatchLanguageModel {
        GoogleBatchLanguageModel(modelID: modelID, config: config)
    }

    /// Creates an experimental Choice/Score/Boolean evaluation model using Gemini.
    public func evaluationModel(_ modelID: String) throws -> any AIEvaluationModelV4 {
        EvaluationLanguageModel(
            model: GoogleBatchLanguageModel(modelID: modelID, config: config),
            providerID: googleEvaluationProviderID(from: providerID)
        )
    }

    public func nativeDecisionModel(_ modelID: String) -> GoogleDecisionModel { GoogleDecisionModel(modelID: modelID, config: config) }

    public func decisionModel(_ modelID: String) throws -> any AIDecisionModelV4 {
        if modelID.hasPrefix("gemini-decision-") { return nativeDecisionModel(modelID) }
        return DecisionLanguageModel(
            model: try languageModel(modelID),
            providerID: String(googleEvaluationProviderID(from: providerID).dropLast(".evaluation".count)) + ".decision"
        )
    }

    public func extractionModel(_ modelID: String) throws -> any AIExtractionModelV4 {
        let root = providerID.hasSuffix(".generative-ai") ? String(providerID.dropLast(".generative-ai".count)) : providerID
        return AIExtractionLanguageModel(model: try languageModel(modelID), providerID: root + ".extraction")
    }

    public func experimentalDecisionModel(_ modelID: String) throws -> any AIDecisionModelV4 {
        try decisionModel(modelID)
    }

    /// Provider-owned Batch V4 service. The model-bound factory above remains
    /// available as a source-compatible text-batch shim.
    public func experimentalBatch() -> any AIBatchProvider {
        GoogleBatchProvider(config: config)
    }

    public func interactionsModel(_ modelID: String) -> any LanguageModel {
        GoogleInteractionsLanguageModel(modelID: modelID, agent: nil, config: config)
    }

    public func interactionsAgent(_ agentName: String) -> any LanguageModel {
        GoogleInteractionsLanguageModel(modelID: agentName, agent: agentName, config: config)
    }

    public func files() -> any AIFileClient {
        GoogleFileClient(providerID: config.providerID, config: config)
    }

    /// Gemini Live over a native WebSocket. Mint client secrets on a trusted server.
    public func realtimeModel(_ modelID: String) -> GoogleRealtimeModel {
        GoogleRealtimeModel(modelID: modelID, config: config)
    }

    /// Select the server-side Interactions endpoint for turn-based or continuous audio.
    public func realtimeModel(_ modelID: String, api: GoogleRealtimeAPI,
                              conversation: AIRealtimeConversationMode? = nil) throws -> any AIRealtimeModelV4 {
        switch api {
        case .live:
            guard conversation == nil else {
                throw AIError.invalidArgument(argument: "conversation", message: "Google realtime conversation requires api \"interactions\".")
            }
            return realtimeModel(modelID)
        case .interactions:
            return GoogleInteractionsRealtimeModel(modelID: modelID, config: config, conversation: conversation ?? .turnBased)
        }
    }

    public func speechTranslation(_ modelID: String) -> GoogleSpeechTranslationModel {
        GoogleSpeechTranslationModel(modelID: modelID, config: config)
    }

    public func speechTranslationModel(_ modelID: String) throws -> any SpeechTranslationModel { speechTranslation(modelID) }

    @available(*, deprecated, renamed: "speechTranslation(_:)")
    public func translation(_ modelID: String) -> GoogleSpeechTranslationModel { speechTranslation(modelID) }

    public func embeddingModel(_ modelID: String) throws -> any EmbeddingModel {
        GoogleEmbeddingModel(modelID: modelID, config: config)
    }

    public func imageModel(_ modelID: String) throws -> any ImageModel {
        GoogleImageGenerationModel(modelID: modelID, config: config)
    }

    public func videoModel(_ modelID: String) throws -> any VideoModel {
        GoogleVideoGenerationModel(modelID: modelID, config: config)
    }

    public func transcriptionModel(_ modelID: String) throws -> any TranscriptionModel {
        makeTranscriptionModel(modelID)
    }

    public func streamingTranscriptionModel(_ modelID: String) -> any StreamingTranscriptionModel {
        makeTranscriptionModel(modelID)
    }

    private func makeTranscriptionModel(_ modelID: String) -> GoogleTranscriptionModel {
        let root = String(googleEvaluationProviderID(from: providerID).dropLast(".evaluation".count))
        return GoogleTranscriptionModel(modelID: modelID, config: config.withProviderID(root + ".transcription"))
    }

    public func speechModel(_ modelID: String) throws -> any SpeechModel {
        GoogleSpeechModel(modelID: modelID, config: config.withProviderID("\(providerID).speech"))
    }

    public func rerankingModel(_ modelID: String) throws -> any RerankingModel {
        throw AIError.unsupportedModel(provider: providerID, capability: .reranking, modelID: modelID)
    }
}

private func googleEvaluationProviderID(from languageProviderID: String) -> String {
    if languageProviderID.hasSuffix(".generative-ai") {
        return String(languageProviderID.dropLast(".generative-ai".count)) + ".evaluation"
    }
    return languageProviderID + ".evaluation"
}
public extension AIProviders {
    static func google(configuration: GoogleProviderSettings) throws -> GoogleGenerativeAIProvider {
        try GoogleGenerativeAIProvider(configuration: configuration)
    }
}
