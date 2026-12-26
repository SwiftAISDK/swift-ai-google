import Foundation
import Testing
@testable import SwiftAIGoogle
import SwiftAIProvider
import SwiftAITransport
import SwiftAIProviderUtilities

@Suite("Weekly20261114 Google native decisions and request metadata")
struct Weekly20261114GoogleTests {
    @Test func contextCacheControlIsOptInAndValidatesBeforeNetworkIO() async throws {
        let transport = RecordingTransport(response: jsonResponse(#"{"candidates":[{"content":{"parts":[{"text":"Done"}],"role":"model"},"finishReason":"STOP","index":0}]}"#))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let model = try provider.languageModel("gemini-2.5-flash")
        _ = try await model.generate(.init(messages: [.user("Hello")], providerOptions: ["google": ["cacheControl": ["mode": "OFF"]]]))
        _ = try await model.generate(.init(messages: [.user("Hello")]))
        for mode in ["off", "invalid"] {
            await #expect(throws: (any Error).self) {
                try await model.generate(.init(messages: [.user("Hello")], providerOptions: ["google": ["cacheControl": ["mode": .string(mode)]]]))
            }
        }
        let requests = await transport.requests()
        #expect(requests.count == 2)
        #expect(try decodeJSONBody(#require(requests[0].body))["cacheControl"] == ["mode": "OFF"])
        #expect(try decodeJSONBody(#require(requests[1].body))["cacheControl"] == nil)
    }

    @Test(arguments: ["gemini-4-hydrogen", "gemini-4-hydrogen-001", "gemini-4-neon", "gemini-helium"])
    func interactionsThinkingLevels(_ modelID: String) async throws {
        let transport = RecordingTransport(response: try weeklyInteractionsJSONResponse())
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let model = provider.interactionsModel(modelID)
        let result = try await model.generate(.init(messages: [.user("Hello")], providerOptions: ["google": ["thinkingLevel": "xhigh"]]))
        #expect(result.warnings.isEmpty)
        let request = try #require(await transport.requests().first)
        let body = try decodeJSONBody(#require(request.body))
        #expect(body["model"] == .string(modelID))
        #expect(body["generation_config"]?["thinking_level"] == "xhigh")
        if modelID == "gemini-helium" {
            let minimal = try await model.generate(.init(messages: [.user("Hello")], reasoning: "minimal"))
            #expect(minimal.warnings.isEmpty)
            let second = try #require(await transport.requests().last)
            #expect(try decodeJSONBody(#require(second.body))["generation_config"]?["thinking_level"] == "minimal")
            let endpoints = try #require(googleModelCapabilities(modelID)?.endpoints)
            #expect(endpoints["interactions"]?.capabilities["systemInput"] == true)
            #expect(endpoints["generateContent"]?.capabilities["reasoning"]?["efforts"] == ["minimal", "low", "medium", "high", "xhigh"])
            #expect(endpoints["generateContent"]?.providerOptions?["cacheControl"]?.support == .supported)
        }
    }

    @Test(arguments: ["agentic", "auto"])
    func interactionsVideoProcessing(_ processing: String) throws {
        let url = "https://www.youtube.com/watch?v=abc123"
        let part = AIContentPart.providerReference(mimeType: "video", reference: ["google": url],
            providerMetadata: ["google": ["processing": .string(processing)]])
        let request = LanguageModelRequest(messages: [.init(role: .user, content: [part])])
        let prepared = try googleInteractionsPreparedCall(for: request, modelID: "gemini-helium", agent: nil, stream: false)
        #expect(prepared.body["input"] == [["type": "user_input", "content": [
            ["type": "video", "uri": .string(url), "processing": .string(processing)]
        ]]])
        #expect(GoogleInteractionsFileOptions(processing: .auto).jsonValue == ["processing": "auto"])
    }

    @Test func videoMediaProcessingForFilesAndTools() throws {
        let uri = "https://generativelanguage.googleapis.com/v1beta/files/video"
        let agentic = GoogleFilePartOptions(mediaProcessing: .agentic).jsonValue
        let parts: [AIContentPart] = [
            .providerReference(mimeType: "video/mp4", reference: ["google": "https://www.youtube.com/watch?v=example"],
                               providerMetadata: ["google": agentic]),
            .providerReference(mimeType: "video/mp4", reference: ["google": uri], providerMetadata: ["google": agentic]),
            .file(mimeType: "video/mp4", data: Data([0, 1, 2, 3]),
                  providerMetadata: ["google": GoogleFilePartOptions(mediaProcessing: .static).jsonValue])
        ]
        var warnings: [AIWarning] = []
        let wire = try googleGenerateContentMessageJSON(.init(role: .user, content: parts),
            modelID: "gemini-3.8-flash", warnings: &warnings)
        #expect(wire["parts"] == [
            ["fileData": ["mimeType": "video/mp4", "fileUri": "https://www.youtube.com/watch?v=example"], "mediaProcessing": "AGENTIC"],
            ["fileData": ["mimeType": "video/mp4", "fileUri": .string(uri)], "mediaProcessing": "AGENTIC"],
            ["inlineData": ["mimeType": "video/mp4", "data": "AAECAw=="], "mediaProcessing": "STATIC"]
        ])
        let file = googleInspectionToolFile(mimeType: "video/mp4", source: ["type": "data", "data": "AAECAw=="], options: agentic)
        let tool = googleInspectionToolResult(callID: "call-1", toolName: "load_video", parts: [file])
        let response = try googleGenerateContentMessageJSON(.init(role: .tool, content: [.toolResult(tool)]),
            modelID: "gemini-3.8-flash", warnings: &warnings)
        #expect(response["parts"]?[0] == ["functionResponse": [
            "id": "call-1", "name": "load_video",
            "response": ["name": "load_video", "content": "Tool executed successfully."],
            "parts": [["inlineData": ["mimeType": "video/mp4", "data": "AAECAw=="], "mediaProcessing": "AGENTIC"]]
        ]])
    }

    @Test func videoMediaProcessingNamespacesAndValidation() throws {
        var warnings: [AIWarning] = []
        let vertex = ["googleVertex", "vertex"]
        let url = "https://storage.googleapis.com/bucket/video.mp4"
        for (names, namespace) in [(["google"], "google"), (vertex, "googleVertex"), (vertex, "vertex"), (vertex, "google")] {
            let part = AIContentPart.imageURL(url, providerMetadata: [namespace: GoogleFilePartOptions(mediaProcessing: .agentic, mimeType: "video/mp4").jsonValue])
            let wire = try googleGenerateContentMessageJSON(.init(role: .user, content: [part]),
                modelID: "gemini-3.8-flash", providerOptionsNames: names, warnings: &warnings)
            #expect(wire["parts"]?[0] == ["fileData": ["fileUri": .string(url), "mimeType": "video/mp4"], "mediaProcessing": "AGENTIC"])
        }
        #expect(GoogleFilePartOptions(mediaProcessing: .auto).jsonValue == ["mediaProcessing": "AUTO"])
        for invalid: JSONValue in ["INVALID", .null, true] {
            let part = AIContentPart.file(mimeType: "video/mp4", data: Data([0, 1, 2, 3]),
                                          providerMetadata: ["google": ["mediaProcessing": invalid]])
            #expect(throws: AIError.self) {
                try googleGenerateContentMessageJSON(.init(role: .user, content: [part]),
                    modelID: "gemini-3.8-flash", warnings: &warnings)
            }
        }
    }

    @Test func videoMediaProcessingInGenerateAndStream() async throws {
        let transport = RecordingTransport(responses: [
            jsonResponse(#"{"candidates":[{"content":{"parts":[{"text":"done"}]},"finishReason":"STOP"}]}"#),
            sseResponse(#"data: {"candidates":[{"content":{"parts":[{"text":"done"}]},"finishReason":"STOP"}]}"#)
        ])
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let model = try provider.languageModel("gemini-3.8-flash")
        let url = "https://www.youtube.com/watch?v=example"
        let video = AIContentPart.providerReference(mimeType: "video/mp4", reference: ["google": url],
            providerMetadata: ["google": GoogleFilePartOptions(mediaProcessing: .agentic).jsonValue])
        let request = LanguageModelRequest(messages: [.init(role: .user, content: [video])],
            providerOptions: ["google": ["cacheControl": ["mode": "OFF"]]])
        _ = try await model.generate(request)
        for try await _ in model.stream(request) {}
        let requests = await transport.requests()
        #expect(requests.count == 2)
        for request in requests {
            let body = try decodeJSONBody(#require(request.body))
            #expect(body["cacheControl"] == ["mode": "OFF"])
            #expect(body["contents"] == [["role": "user", "parts": [
                ["fileData": ["mimeType": "video/mp4", "fileUri": .string(url)], "mediaProcessing": "AGENTIC"]
            ]]])
        }
    }

    @Test func decisionsIgnoreUnrelatedFileOptionsAndWarnOnUnsupportedSettings() async throws {
        let transport = RecordingTransport(response: jsonResponse(#"{"answers":{"yes":{"type":"noul","noul":0.9}}}"#))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", baseURL: "https://example.com/v1beta", transport: transport))
        let model = try provider.decisionModel("gemini-decision-2")
        let result = try await model.doDecide(.init(state: [
            .file(mediaType: "image/png", data: .base64("AQID"), providerOptions: ["google": ["referenceType": "mask"]])
        ], questions: ["yes": .boolean(instructions: "Is it true?")],
        providerOptions: ["google": ["mediaResolution": "high", "cachedContent": "cache-id"]]))
        #expect(result.response?.modelID == "gemini-decision-2")
        #expect(result.warnings == [AIWarning(type: "unsupported", feature: "providerOptions.google.cachedContent")])
        let request = try #require(await transport.requests().first)
        #expect(request.url.absoluteString == "https://example.com/v1beta/decisions")
        let body = try decodeJSONBody(#require(request.body))
        #expect(body["model"] == "gemini-decision-2")
        #expect(body["input"] == [["type": "image", "mime_type": "image/png", "resolution": "high", "data": "AQID"]])
    }

    @Test func decisionsPreserveStringErrorCodeAndMessage() async throws {
        let raw = #"{"error":{"message":"* CreateDecisionRequest.questions: must have between 1 and 1000 questions\n","code":"invalid_request"}}"#
        let transport = RecordingTransport(response: AIHTTPResponse(statusCode: 400, headers: [:], body: Data(raw.utf8)))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let model = try provider.decisionModel("gemini-decision-2")
        do {
            _ = try await model.doDecide(.init(state: [.text("text")], questions: ["yes": .boolean(instructions: "Is it true?")]))
            Issue.record("Expected Decisions to reject the request")
        } catch AIError.apiCall(let error) {
            #expect(error.statusCode == 400)
            #expect(error.message == "* CreateDecisionRequest.questions: must have between 1 and 1000 questions\n")
            #expect(try decodeJSONBody(Data(error.responseBody.utf8))["error"]?["code"] == "invalid_request")
        }
    }

    @Test func decisionMediaResolutionFollowsVisualFileOverrides() async throws {
        let transport = RecordingTransport(response: jsonResponse(#"{"answers":{"yes":{"type":"noul","noul":0.9}}}"#))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let model = try provider.decisionModel("gemini-decision-1")
        let result = try await model.doDecide(.init(state: [
            .text("Check these files."),
            .file(mediaType: "image/png", data: .base64("AQID"), providerOptions: ["google": ["resolution": "ultra_high"]]),
            .file(mediaType: "application/pdf", data: .base64("BAUG")),
            .file(mediaType: "video/mp4", data: .url(try #require(URL(string: "https://example.com/clip.mp4")))),
            .file(mediaType: "audio/mp3", data: .base64("BwgJ"))
        ], questions: ["yes": .boolean(instructions: "Is it true?", criteria: nil)],
        providerOptions: ["google": ["mediaResolution": "low"]]))
        #expect(result.warnings.isEmpty)
        let request = try #require(await transport.requests().first)
        let body = try decodeJSONBody(#require(request.body))
        #expect(Set(body.objectValue?.keys.map { $0 } ?? []) == ["model", "input", "questions"])
        #expect(body["input"] == [
            ["type": "text", "text": "Check these files."],
            ["type": "image", "mime_type": "image/png", "resolution": "ultra_high", "data": "AQID"],
            ["type": "document", "mime_type": "application/pdf", "resolution": "low", "data": "BAUG"],
            ["type": "video", "mime_type": "video/mp4", "resolution": "low", "uri": "https://example.com/clip.mp4"],
            ["type": "audio", "mime_type": "audio/mp3", "data": "BwgJ"]
        ])
        await #expect(throws: AIError.invalidArgument(argument: "state[0].providerOptions.google.resolution", message: "Google Decisions does not support resolution for audio.")) {
            try await model.doDecide(.init(state: [
                .file(mediaType: "audio/mp3", data: .base64("BwgJ"), providerOptions: ["google": ["resolution": "high"]])
            ], questions: ["yes": .boolean(instructions: "Is it true?", criteria: nil)]))
        }
        await #expect(throws: AIError.self) {
            try await model.doDecide(.init(state: [.text("test")], questions: ["yes": .boolean(instructions: "Is it true?", criteria: nil)],
                                           providerOptions: ["google": ["mediaResolution": "invalid"]]))
        }
        #expect(await transport.requests().count == 1)
    }

    @Test func nativeDecisionsPreserveOrderedEvidenceAndProbabilities() async throws {
        let raw = #"{"answers":{"yes":{"type":"noul","noul":0.9,"confidence":0.8},"team":{"type":"choice","choice":"a","probabilities":{"a":0.7,"b":0.3}},"score":{"type":"score","score":0.5,"probabilities":{"0":0.5,"1":0.5},"legend":{"0":"low","1":"high"}}},"usage":{"total_input_tokens":193,"total_output_tokens":0,"input_tokens_by_modality":[{"modality":"text","tokens":193}]}}"#
        let transport = RecordingTransport(response: jsonResponse(raw))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", baseURL: "https://example.com/v1beta", headers: ["x-provider": "configured"], transport: transport))
        let model = try provider.decisionModel("gemini-decision-1")
        #expect(model.providerID == "google.decision")
        let result = try await model.doDecide(.init(state: [.text("text"), .json(["data": 1]), .file(mediaType: "audio/wav", data: .data(Data([1,2]))), .file(mediaType: "application/pdf", data: .url(URL(string: "https://example.com/file.pdf")!))],
            questions: ["yes": .boolean(instructions: "Is it true?", criteria: ["true": "yes", "false": .null]),
                        "team": .choice(instructions: ["question": "Choose"], criteria: ["a": "One", "b": .null]),
                        "score": .score(instructions: "Rate", criteria: ["low", "high"])], headers: ["x-call": "forwarded"]))
        #expect(result.answers["yes"] == .boolean(probability: 0.9))
        #expect(result.answers["score"] == .score(score: 0.5, probabilities: ["0": 0.5, "1": 0.5]))
        #expect(result.usage?.inputTokens == 193); #expect(result.usage?.outputTokens == 0)
        #expect(result.providerMetadata["google"]?["confidence"]?["yes"] == 0.8)
        #expect(result.providerMetadata["google"]?["legend"]?["score"]?["1"] == "high")
        let request = try #require(await transport.requests().first)
        let body = try decodeJSONBody(#require(request.body))
        #expect(request.url.path == "/v1beta/decisions")
        #expect(request.headers["x-goog-api-key"] == "key"); #expect(request.headers["x-call"] == "forwarded")
        #expect(body["input"]?[0] == ["type": "text", "text": "text"])
        #expect(body["input"]?[2] == ["type": "audio", "mime_type": "audio/wav", "data": "AQI="])
        #expect(body["questions"]?["yes"]?["criteria"] == ["true_description": "yes"])
    }
    @Test func customNativeDecisionFactoryAndLegacyDecisionRoutingAreExplicit() throws {
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", name: "custom"))
        #expect(try provider.decisionModel("gemini-3.8-flash") is DecisionLanguageModel)
        #expect(provider.nativeDecisionModel("custom-decision").providerID == "custom.decision")
        #expect(try provider.extractionModel("gemini-3.8-flash").providerID == "custom.extraction")
    }
    @Test func extractionUsesSharedTypedContractWithGeminiStructuredOutput() async throws {
        let transport = RecordingTransport(response: jsonResponse(#"{"candidates":[{"content":{"parts":[{"text":"{\"f0\":42}"}]},"finishReason":"STOP"}]}"#))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let result = try await provider.extractionModel("gemini-3.8-flash").doExtract(.init(state: [.text("Total: 42 EUR")], fields: ["total": .init(type: .number, instructions: "Invoice total", unit: "EUR")]))
        #expect(result.answers["total"]?.value == 42)
        let request = try #require(await transport.requests().first)
        #expect(request.url.path.hasSuffix(":generateContent"))
        let body = try decodeJSONBody(#require(request.body))
        #expect(body["generationConfig"]?["responseMimeType"] == "application/json")
    }

    @Test func safetyBlockReturnsRefusalsAndUnsupportedOptionsWarn() async throws {
        let transport = RecordingTransport(response: jsonResponse(#"{"prompt_feedback":{"block_reason":"SAFETY","block_reason_message":"blocked"}}"#))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        let result = try await provider.nativeDecisionModel("custom").doDecide(.init(state: [], questions: ["q": .boolean(instructions: "Question")], maxOutputTokens: 50, reasoning: "high", providerOptions: ["google": ["thinkingConfig": [:]]]))
        #expect(result.answers["q"] == .refusal)
        #expect(Set(result.warnings.compactMap(\.feature)) == ["maxOutputTokens", "reasoning", "providerOptions.google.thinkingConfig"])
    }
    @Test(arguments: [JSONValue.object(["answers": [:]]), ["answers": ["q": ["type": "noul", "noul": 1.1]]], ["answers": ["q": ["type": "choice", "choice": "unknown", "probabilities": [:]]]]])
    func invalidNativeAnswersFail(_ response: JSONValue) async throws {
        let transport = RecordingTransport(response: .init(statusCode: 200, body: try encodeJSONBody(response)))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport))
        await #expect(throws: AIError.self) { try await provider.nativeDecisionModel("m").doDecide(.init(state: [], questions: ["q": .boolean(instructions: "Question")])) }
    }
    @Test func invalidQuestionsAndReferencesFailBeforeRequest() async throws {
        let transport = RecordingTransport(response: jsonResponse("{}"))
        let model = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport)).nativeDecisionModel("m")
        for questions: [String: AIDecisionQuestion] in [[:], ["q": .boolean()], ["q": .choice(instructions: "Q", criteria: ["a": "one"])]] {
            await #expect(throws: AIError.self) { try await model.doDecide(.init(state: [], questions: questions)) }
        }
        await #expect(throws: AIDecisionUnsupportedQuestionTypeError.self) { try await model.doDecide(.init(state: [], questions: ["q": .box(instructions: "Q")])) }
        await #expect(throws: AIDecisionUnsupportedFunctionalityError.self) { try await model.doDecide(.init(state: [.file(mediaType: "image/png", data: .reference("f"))], questions: ["q": .boolean(instructions: "Q")])) }
        #expect(await transport.requests().isEmpty)
    }
    @Test(arguments: ["gemini-4-hydrogen", "models/gemini-4-hydrogen-eap"])
    func hydrogenSupportsXhighAndLowMinimum(_ modelID: String) throws {
        var warnings: [AIWarning] = []
        #expect(googleThinkingConfig(for: "xhigh", modelID: modelID, warnings: &warnings) == ["thinkingLevel": "xhigh"])
        #expect(warnings.isEmpty)
        #expect(googleThinkingConfig(for: "none", modelID: modelID, warnings: &warnings) == ["thinkingLevel": "low"])
    }
    @Test func serviceTierHeaderFallbackHasBodyPrecedenceInGenerateAndStream() async throws {
        for tier: JSONValue in [.null, "priority"] {
            let raw: JSONValue = ["candidates": [["content": ["parts": [["text": "ok"]]], "finishReason": "STOP"]], "usageMetadata": ["serviceTier": tier]]
            let transport = RecordingTransport(response: .init(statusCode: 200, headers: ["x-gemini-service-tier": "flex"], body: try encodeJSONBody(raw)))
            let model = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "key", transport: transport)).languageModel("gemini-4-carbon")
            let expected: JSONValue = tier == .null ? "flex" : tier
            #expect(try await model.generate(.init(messages: [.user("Hi")])).providerMetadata["google"]?["serviceTier"] == expected)
            var state = GoogleGenerateContentStreamState(response: .init(statusCode: 200, headers: ["X-Gemini-Service-Tier": "flex"]), includeRawChunks: false, modelID: "m", warnings: [])
            _ = state.apply(raw)
            let finish = state.finish().compactMap { part -> [String: JSONValue]? in
                if case let .finishMetadata(_, _, metadata) = part { return metadata }; return nil
            }
            #expect(finish.first?["google"]?["serviceTier"] == expected)
        }
    }
    @Test func documentDedupUsesFullURIAndFileStoreTitle() {
        let contexts: [JSONValue] = [["uri": "gs://bucket/a/report.pdf"], ["uri": "gs://bucket/b/report.pdf"], ["fileSearchStore": "stores/a", "title": "One"], ["fileSearchStore": "stores/a", "title": "Two"]]
        let sources = contexts.enumerated().compactMap { googleGroundingChunkSource(from: ["retrievedContext": $0.element], index: $0.offset) }
        #expect(Set(sources.map(googleSourceDeduplicationKey)).count == 4)
    }
    @Test func documentSourcesStreamAndDeduplicateAcrossChunks() throws {
        var state = GoogleGenerateContentStreamState(response: .init(statusCode: 200), includeRawChunks: false, modelID: "m", warnings: [])
        let raw: JSONValue = ["candidates": [["groundingMetadata": ["groundingChunks": [
            ["retrievedContext": ["uri": "gs://bucket/a/report.pdf", "title": "A"]],
            ["retrievedContext": ["uri": "gs://bucket/b/report.pdf", "title": "B"]],
            ["retrievedContext": ["fileSearchStore": "stores/a", "title": "One"]]]]]]]
        let first = state.apply(raw).compactMap { part -> AISource? in if case let .source(source) = part { return source }; return nil }
        let second = state.apply(raw).compactMap { part -> AISource? in if case let .source(source) = part { return source }; return nil }
        #expect(first.map(\.sourceType) == ["document", "document", "document"])
        #expect(first.map(\.title) == ["A", "B", "One"])
        #expect(second.isEmpty)
    }

    @Test func dottedArrayIndexesRemainContiguousAndObjectDigitsStayKeys() {
        var accumulator = GoogleJSONResponseArgumentAccumulator()
        _ = accumulator.apply([["jsonPath": "$.rows[0][0]", "stringValue": "a", "willContinue": true],
            ["jsonPath": "$.rows.0.0", "stringValue": "b"], ["jsonPath": "$.rows.0.4", "stringValue": "ignored"],
            ["jsonPath": "$.rows.0.1", "stringValue": "c"], ["jsonPath": "$.rows.1[0]", "stringValue": "d"]])
        _ = accumulator.finish()
        #expect(accumulator.jsonText == #"{"rows":[["ab","c"],["d"]]}"#)
        var object = GoogleJSONResponseArgumentAccumulator()
        _ = object.apply([["jsonPath": "$.items.01.name", "stringValue": "a"]]); _ = object.finish()
        #expect(object.jsonText == #"{"items":{"01":{"name":"a"}}}"#)
    }
}
