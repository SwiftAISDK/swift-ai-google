import Testing
import SwiftAIProvider
import SwiftAITransport
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.128: google-model-capabilities.test.ts and google-language-model.test.ts.
@Suite struct GoogleModelRoutingCurrentReleaseTests {
    private static let capabilityCases: [(String, Bool, Bool, Bool)] = [
        ("gemini-pro", false, false, false),
        ("gemini-pro-vision", false, false, false),
        ("gemini-1.5-flash", false, false, false),
        ("gemini-robotics-er-1.5-preview", false, false, false),
        ("gemini-2.0-flash", true, false, false),
        ("gemini-2.5-flash", true, true, false),
        ("eu.gemini-2.5-flash", true, true, false),
        ("gemini-3.1-pro-preview", true, true, true),
        ("au.gemini-3.5-flash", true, true, true),
        ("gemini-99-pro-preview", true, true, true),
        ("gemini-ultra-latest", true, true, true),
        ("nano-banana-pro-preview", true, false, false)
    ]

    @Test(arguments: capabilityCases)
    func resolvesToolCapabilities(
        modelID: String,
        providerTools: Bool,
        fileSearch: Bool,
        mixedTools: Bool
    ) {
        let actual = googleModelCapabilities(for: modelID)
        #expect(actual.supportsGemini2Tools == providerTools)
        #expect(actual.supportsFileSearch == fileSearch)
        #expect(actual.supportsMixedTools == mixedTools)
    }

    private static let reasoningCases: [(String, String, String)] = [
        ("gemini-4-hydrogen-001", "xhigh", "xhigh"),
        ("models/gemini-4-hydrogen-001", "xhigh", "xhigh"),
        ("gemini-4-hydrogen", "max", "xhigh"),
        ("gemini-4-hydrogen", "minimal", "low"),
        ("gemini-4-neon", "xhigh", "xhigh"),
        ("gemini-4-neon", "max", "xhigh"),
        ("gemini-4-neon", "minimal", "low"),
        ("gemini-4-argon", "xhigh", "high"),
        ("gemini-4-carbon", "xhigh", "high"),
        ("gemini-4-hydrogenous", "xhigh", "high"),
        ("gemini-3.7-flash-preview", "minimal", "low"),
        ("gemini-3.7-flash-preview", "none", "low"),
        ("gemini-flash-latest", "minimal", "low"),
        ("gemini-nano-banana-2.1", "low", "minimal"),
        ("gemini-flash-latest", "none", "low"),
        ("models/gemini-3.7-flash", "minimal", "low"),
        ("gemini-3.8-flash", "minimal", "low"),
        ("gemini-3.10-flash-preview", "minimal", "low"),
        ("gemini-4.0-flash", "minimal", "low"),
        ("gemini-3-flash-preview", "minimal", "minimal"),
        ("gemini-3.6-flash", "minimal", "minimal"),
        ("gemini-3.7-flash-lite", "minimal", "minimal"),
        ("gemini-3.10-flash-lite-preview", "minimal", "minimal"),
        ("gemini-flash-lite-latest", "minimal", "minimal"),
        ("au.gemini-3.5-flash", "none", "minimal"),
        ("eu.gemini-3.5-flash", "none", "minimal"),
        ("us.gemini-3.1-pro", "none", "low"),
        ("gemini-3.5-pro", "none", "low"),
        ("gemini-3.5-pro", "minimal", "low"),
        ("gemini-3.1-pro", "none", "low"),
        ("gemini-3.1-pro", "minimal", "low")
    ]

    @Test(arguments: reasoningCases)
    func usesThinkingLevelsRecommendedByTheCurrentCatalog(modelID: String, reasoning: String, expected: String) async throws {
        let response = jsonResponse(#"""
        {
          "candidates": [{
            "content": {"parts": [{"text": "response"}], "role": "model"},
            "finishReason": "STOP",
            "safetyRatings": [
              {"category": "HARM_CATEGORY_SEXUALLY_EXPLICIT", "probability": "NEGLIGIBLE"},
              {"category": "HARM_CATEGORY_HATE_SPEECH", "probability": "NEGLIGIBLE"},
              {"category": "HARM_CATEGORY_HARASSMENT", "probability": "NEGLIGIBLE"},
              {"category": "HARM_CATEGORY_DANGEROUS_CONTENT", "probability": "NEGLIGIBLE"}
            ]
          }],
          "usageMetadata": {"promptTokenCount": 1, "candidatesTokenCount": 2, "totalTokenCount": 3}
        }
        """#)
        let transport = RecordingTransport(response: response)
        let provider = try AIProviders.google(configuration: .init(apiKey: "test-api-key", transport: transport))
        let model = try provider.languageModel(modelID)
        _ = try await model.generate(.init(messages: [.user("Hello")], reasoning: reasoning))
        let body = try decodeJSONBody(try #require((await transport.requests()).first?.body))
        #expect(body["generationConfig"]?["thinkingConfig"]?["thinkingLevel"] == .string(expected))
    }

    @Test func listedNanoBananaDoesNotAddFunctionToolFeaturesFromFamilyFallback() throws {
        let modelID = "gemini-nano-banana-2.1"
        let capabilities = googleModelCapabilities(for: modelID)
        #expect(!capabilities.supportsMixedTools)
        #expect(!capabilities.requiresThoughtSignatures)
        #expect(!capabilities.supportsFunctionResponseParts)
        #expect(capabilities.supportsFileSearch)
        #expect(googleModelCapabilities(for: "models/gemini-nano-banana-2.1").requiresThoughtSignatures)

        let tool: JSONValue = ["type": "object", "properties": [:]]
        let request = LanguageModelRequest(
            messages: [.user("Hi!")],
            responseFormat: .json(schema: tool),
            tools: ["custom": tool],
            toolChoice: ["type": "required"]
        )
        let prepared = googlePrepareJSONResponseToolRequest(request, modelID: modelID)
        #expect(prepared.name == nil)
        #expect(prepared.request.responseFormat == request.responseFormat)
        var warnings: [AIWarning] = []
        #expect(googleThinkingConfig(for: "minimal", modelID: modelID, warnings: &warnings) == ["thinkingLevel": "minimal"])
    }
}
