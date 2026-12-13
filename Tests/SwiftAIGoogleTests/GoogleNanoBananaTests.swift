import Foundation
import Testing
import SwiftAIProvider
import SwiftAITransport
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.139 convert-to-google-messages, google-language-model,
// convert-to-google-interactions-input and google-interactions-language-model.
@Suite struct GoogleNanoBananaTests {
    private let id = "gemini-nano-banana-3"

    @Test func generateContentBaseAndMask() throws {
        let base = GoogleFilePartOptions(imageReferenceType: .baseImage)
        let mask = GoogleFilePartOptions(imageReferenceType: .mask)
        let prompt = AIMessage(role: .user, content: [
            .file(mimeType: "image/png", data: Data([1, 2, 3]), providerMetadata: ["google": base.jsonValue]),
            .file(mimeType: "image/png", data: Data([4, 5, 6]), providerMetadata: ["google": mask.jsonValue]),
            .text("Replace the mug inside the mask.")
        ])
        var warnings: [AIWarning] = []
        let converted = try googleGenerateContentPrompt([prompt], options: .init(modelID: id), warnings: &warnings)
        let expected: JSONValue = [
            ["inlineData": ["mimeType": "image/png", "data": "AQID"], "imageMetadata": ["referenceType": "BASE_IMAGE"]],
            ["inlineData": ["mimeType": "image/png", "data": "BAUG"], "imageMetadata": ["referenceType": "MASK"]],
            ["text": "Replace the mug inside the mask."]
        ]
        #expect(converted.contents.first?["parts"] == expected)
        #expect(warnings.isEmpty)
        #expect(GoogleInteractionsFileOptions(referenceType: .baseImage).jsonValue == ["referenceType": "base_image"])
        #expect(GoogleInteractionsFileOptions(referenceType: .mask).jsonValue == ["referenceType": "mask"])
    }

    @Test func generateContentOptionsAndReasoning() async throws {
        let url = try #require(Bundle.module.url(forResource: "google-text", withExtension: "json"))
        let transport = RecordingTransport(response: AIHTTPResponse(statusCode: 200, body: try Data(contentsOf: url)))
        let google = try AIProviders.google(configuration: .init(apiKey: "test", transport: transport))
        let model = try google.languageModel(id)
        let config: JSONValue = ["imageSize": "8K", "background": "TRANSPARENT", "task": "UPSCALE"]
        let response = try await model.generate(.init(messages: [.user("Hello")], providerOptions: ["google": ["imageConfig": config]]))
        let body = try decodeJSONBody(try #require(await transport.requests().first?.body))
        #expect(body["generationConfig"]?["imageConfig"] == config)
        #expect(response.warnings.isEmpty)
        for (reasoning, level) in [("low", "minimal"), ("none", "minimal"), ("xhigh", "high")] {
            _ = try await model.generate(.init(messages: [.user("Hello")], reasoning: reasoning))
            let sent = try decodeJSONBody(try #require(await transport.requests().last?.body))
            #expect(sent["generationConfig"]?["thinkingConfig"]?["thinkingLevel"] == .string(level))
        }
        let image = try google.imageModel(id)
        #expect(await image.supportsFileInputs == true)
        #expect(await image.supportsMaskInputs == false)
        let catalog = try #require(googleModelCapabilities(id))
        #expect(Set(catalog.endpoints.keys) == ["generateContent", "interactions", "image"])
        #expect(catalog.endpoints["generateContent"]?.capabilities["reasoning"]?["efforts"] == ["minimal", "medium", "high"])
        #expect(!googleModelCapabilities(for: id).hasNativeFunctionTools)
    }

    @Test func interactionsImageConfigAndReasoning() throws {
        let options: JSONValue = ["responseFormat": [["type": "image", "imageSize": "8K", "background": "transparent"]],
                                  "imageTask": "svg_layering"]
        let request = LanguageModelRequest(messages: [.user("Hello")], providerOptions: ["google": options])
        let call = try googleInteractionsPreparedCall(for: request, modelID: id, agent: nil, stream: false)
        #expect(call.body["response_format"] == [["type": "image", "image_size": "8K", "background": "transparent"]])
        #expect(call.body["generation_config"] == ["image_config": ["task": "svg_layering"]])
        #expect(call.warnings.isEmpty)
        let reasoning = try googleInteractionsPreparedCall(for: .init(messages: [.user("Hello")], reasoning: "low"),
                                                            modelID: id, agent: nil, stream: false)
        #expect(reasoning.body["generation_config"]?["thinking_level"] == "minimal")
        #expect(reasoning.warnings == [.init(type: "compatibility", feature: "reasoning",
                                             message: #"reasoning "low" is not directly supported by this model. mapped to effort "minimal"."#)])
        let agent = try googleInteractionsPreparedCall(for: request, modelID: id, agent: "agent", stream: false)
        #expect(agent.body["generation_config"] == nil)
        #expect(agent.warnings.contains { $0.message?.contains("imageTask") == true })
    }
}
