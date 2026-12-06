import SwiftAIProvider
import SwiftAITransport
import Testing
@testable import SwiftAIGoogle

// google-language-model.test.ts.
@Suite struct GoogleGenerateContentMetadataUpstreamTests {
    @Test(arguments: ["gemini-2.5-flash", "gemini-3-pro-image-preview", "gemini-3.1-flash-image-preview"])
    func warnsWhenThePublishedModelCannotMixTools(_ modelID: String) throws {
        let tools: [String: JSONValue] = [
            "testFunction": ["type": "function", "description": "A test function", "inputSchema": ["type": "object", "properties": [:]]],
            "google_search": GoogleTools.googleSearch()
        ]
        let result = try #require(try googlePrepareTools(from: tools, toolChoice: nil, modelID: modelID, isVertexProvider: false))
        #expect(result.tools == [["googleSearch": [:]]])
        #expect(result.toolConfig == nil)
        #expect(result.warnings == [AIWarning(type: "unsupported", feature: "combination of function and provider-defined tools")])
    }

    @Test(arguments: [nil as JSONValue?, .null])
    func keepsURLContextEntriesWithoutARetrievalStatus(_ retrievalStatus: JSONValue?) async throws {
        let entry: JSONValue = .object([
            "retrievedUrl": .string("https://example.com/weather"),
            "urlRetrievalStatus": retrievalStatus
        ])
        let metadata: JSONValue = ["urlMetadata": .array([entry])]
        let response: JSONValue = [
            "candidates": [[
                "content": ["role": "model", "parts": [["text": "Unable to retrieve the page."]]],
                "finishReason": "STOP",
                "urlContextMetadata": metadata
            ]],
            "usageMetadata": ["promptTokenCount": 10, "candidatesTokenCount": 5, "totalTokenCount": 15]
        ]
        let transport = RecordingTransport(response: AIHTTPResponse(statusCode: 200, body: try encodeJSONBody(response)))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "gemini-key", transport: transport))
        let result = try await provider.languageModel("gemini-2.0-pro").generate(.init(
            messages: [.user("Check the weather.")],
            tools: ["url_context": GoogleTools.urlContext()]
        ))
        #expect(result.text == "Unable to retrieve the page.")
        #expect(result.providerMetadata["google"]?["urlContextMetadata"] == metadata)
    }

    @Test func preservesDistinctResultsForParallelServerToolCalls() async throws {
        let transport = RecordingTransport(response: jsonResponse("""
        {"candidates":[{"content":{"parts":[
          {"toolCall":{"toolType":"GOOGLE_SEARCH_WEB","args":{"query":"Tokyo population"},"id":"call-a1"},"thoughtSignature":"sig-a1"},
          {"toolCall":{"toolType":"GOOGLE_SEARCH_WEB","args":{"query":"Lisbon population"},"id":"call-b1"},"thoughtSignature":"sig-b1"},
          {"toolResponse":{"toolType":"GOOGLE_SEARCH_WEB","response":{"results":[{"title":"Tokyo"}]},"id":"call-a1"}},
          {"toolResponse":{"toolType":"GOOGLE_SEARCH_WEB","response":{"results":[{"title":"Lisbon"}]},"id":"call-b1"}}
        ]},"finishReason":"STOP"}]}
        """))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "gemini-key", transport: transport))
        let result = try await provider.languageModel("gemini-3-pro").generate(.init(messages: [.user("Search.")]))

        #expect(result.toolCalls.map(\.id) == ["call-a1", "call-b1"])
        #expect(result.toolCalls.map(\.name) == ["server:GOOGLE_SEARCH_WEB", "server:GOOGLE_SEARCH_WEB"])
        #expect(result.toolCalls.allSatisfy { $0.providerExecuted })
        #expect(result.toolResults.map(\.toolCallID) == ["call-a1", "call-b1"])
        #expect(result.toolResults.map { $0.providerMetadata["google"]?["serverToolCallId"]?.stringValue } == ["call-a1", "call-b1"])
        #expect(result.toolResults.map { $0.result["results"]?[0]?["title"]?.stringValue } == ["Tokyo", "Lisbon"])
    }

    @Test func emitsMissingURLRetrievalStatusInStreamFinishMetadata() async throws {
        let transport = RecordingTransport(response: sseResponse("""
        data: {"candidates":[{"content":{"parts":[{"text":"test"}],"role":"model"},"finishReason":"STOP","urlContextMetadata":{"urlMetadata":[{"retrievedUrl":"https://example.com/weather"}]}}]}
        """))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "gemini-key", transport: transport))
        let model = try provider.languageModel("gemini-2.0-pro")
        var urlContext: JSONValue?
        for try await event in model.stream(.init(messages: [.user("Check the weather.")])) {
            if case let .finishMetadata(_, _, metadata) = event { urlContext = metadata["google"]?["urlContextMetadata"] }
        }
        #expect(urlContext == ["urlMetadata": [["retrievedUrl": "https://example.com/weather"]]])
    }

    @Test func streamsParallelServerToolResultsWithTheirOriginalIDs() async throws {
        let transport = RecordingTransport(response: sseResponse("""
        data: {"candidates":[{"content":{"parts":[{"toolCall":{"toolType":"GOOGLE_SEARCH_WEB","args":{"query":"Tokyo population"},"id":"sc-a1"},"thoughtSignature":"sig-a1"},{"toolCall":{"toolType":"GOOGLE_SEARCH_WEB","args":{"query":"Lisbon population"},"id":"sc-b1"},"thoughtSignature":"sig-b1"}]}}]}

        data: {"candidates":[{"content":{"parts":[{"toolResponse":{"toolType":"GOOGLE_SEARCH_WEB","response":{"results":[{"title":"Tokyo"}]},"id":"sc-a1"}},{"toolResponse":{"toolType":"GOOGLE_SEARCH_WEB","response":{"results":[{"title":"Lisbon"}]},"id":"sc-b1"}}]}}]}

        data: {"candidates":[{"content":{"parts":[{"text":"Done."}]},"finishReason":"STOP"}],"usageMetadata":{"promptTokenCount":10,"candidatesTokenCount":20,"totalTokenCount":30}}
        """))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "gemini-key", transport: transport))
        let model = try provider.languageModel("gemini-3-pro-preview")
        var calls: [AIToolCall] = []
        var results: [AIToolResult] = []
        for try await event in model.stream(.init(
            messages: [.user("Search.")], tools: ["google_search": GoogleTools.googleSearch()]
        )) {
            if case let .toolCall(call) = event { calls.append(call) }
            if case let .toolResult(result) = event { results.append(result) }
        }
        #expect(calls.map(\.id) == ["sc-a1", "sc-b1"])
        #expect(results.map(\.toolCallID) == ["sc-a1", "sc-b1"])
        #expect(results.map { $0.providerMetadata["google"]?["serverToolCallId"]?.stringValue } == ["sc-a1", "sc-b1"])
    }

    @Test(arguments: [
        "HARM_CATEGORY_IMAGE_HATE", "HARM_CATEGORY_IMAGE_DANGEROUS_CONTENT",
        "HARM_CATEGORY_IMAGE_HARASSMENT", "HARM_CATEGORY_IMAGE_SEXUALLY_EXPLICIT", "HARM_CATEGORY_JAILBREAK"
    ])
    func forwardsTheAdditionalSafetyCategories(_ category: String) async throws {
        let transport = RecordingTransport(response: jsonResponse(#"{"candidates":[{"content":{"parts":[{"text":"Done."}]},"finishReason":"STOP"}]}"#))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "gemini-key", transport: transport))
        let safety: JSONValue = [["category": .string(category), "threshold": "BLOCK_ONLY_HIGH"]]
        _ = try await provider.languageModel("gemini-2.0-pro").generate(.init(
            messages: [.user("Hello.")], providerOptions: ["google": ["safetySettings": safety]]
        ))
        let request = try #require(await transport.requests().first)
        let body = try decodeJSONBody(try #require(request.body))
        #expect(body["safetySettings"] == safety)
    }
}
