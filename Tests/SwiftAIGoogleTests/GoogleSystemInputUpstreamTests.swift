import Testing
import SwiftAIProvider
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.133, convert-to-google-interactions-input.test.ts,
// google-interactions-language-model.test.ts and google-json-accumulator.test.ts.
@Suite struct GoogleSystemInputUpstreamTests {
    private let user = AIMessage.user("Hello")
    private let assistant = AIMessage.assistant("Hi")
    private let model = "gemini-4-carbon"

    @Test func separatesLeadingInstructionsAndMergesConsecutiveUpdates() throws {
        let call = try prepared([.system("Baseline one"), .system("Baseline two"), user, assistant,
                                 .system("Use Spanish"), .system("Be brief"), user])
        let expected: JSONValue = [
            ["type": "user_input", "content": [["type": "text", "text": "Hello"]]],
            ["type": "model_output", "content": [["type": "text", "text": "Hi"]]],
            ["type": "system_input", "content": [["type": "text", "text": "Use Spanish"], ["type": "text", "text": "Be brief"]]],
            ["type": "user_input", "content": [["type": "text", "text": "Hello"]]]
        ]
        #expect(call.body["system_instruction"] == "Baseline one\n\nBaseline two")
        #expect(call.body["input"] == expected)
        #expect(call.warnings.isEmpty)
    }

    @Test(arguments: ["gemini-4-carbon", "gemini-4-neon", "gemini-4-hydrogen"])
    func projectsExplicitUpdateAndPreservesPositionAfterCompaction(_ modelID: String) throws {
        let options: [String: JSONValue] = ["google": ["previousInteractionId": "prior"]]
        let explicit = try prepared(
            [.system("Baseline"), system("Use Spanish", options: ["systemInput": true]), user],
            options: options, modelID: modelID
        )
        #expect(explicit.body["system_instruction"] == "Baseline")
        #expect(explicit.body["previous_interaction_id"] == "prior")
        #expect(explicit.body["input"] == [
            ["type": "system_input", "content": [["type": "text", "text": "Use Spanish"]]],
            ["type": "user_input", "content": [["type": "text", "text": "Hello"]]]
        ])

        let stored = AIMessage(role: .assistant, content: [.text("Hi", providerMetadata: ["google": ["interactionId": "prior"]])])
        let compacted = try prepared([stored, .system("Use Spanish"), user], options: options, modelID: modelID)
        #expect(compacted.body["system_instruction"] == nil)
        #expect(compacted.body["input"]?.arrayValue?.compactMap { $0["type"]?.stringValue } == ["system_input", "user_input"])
    }

    @Test(arguments: ["gemini-2.5-flash", "gemini-4-argon", "gemini-99-pro-preview", "gemini-4-hydrogen-preview"], [false, true])
    func rejectsSystemInputForUnsupportedModels(_ modelID: String, _ stream: Bool) throws {
        let messages = [system("Use Spanish", options: ["systemInput": true]), user]
        #expect(throws: AIError.invalidArgument(
            argument: "prompt", message: "google.interactions system_input is unsupported for model \"\(modelID)\"."
        )) {
            try googleInteractionsPreparedCall(for: .init(messages: messages), modelID: modelID, agent: nil, stream: stream)
        }
    }

    @Test func addsAndRemovesRegisteredFunctionsAndOmitsDeferredToolFromRequest() throws {
        let schema: JSONValue = ["type": "object", "properties": [:]]
        let call = try prepared([system("", options: ["addedTools": ["escalate"], "removedTools": ["refund"]]), user], tools: [
            "escalate": ["description": "Escalate an issue", "inputSchema": schema, "providerOptions": ["google": ["omitFromRequestTools": true]]],
            "refund": ["inputSchema": schema]
        ])
        #expect(call.body["system_instruction"] == nil)
        #expect(call.body["input"]?[0] == [
            "type": "system_input", "content": [],
            "added_tools": [["type": "function", "name": "escalate", "description": "Escalate an issue", "parameters": schema]],
            "removed_tools": [["type": "function", "name": "refund"]]
        ])
        #expect(call.body["tools"] == [["type": "function", "name": "refund", "description": "", "parameters": schema]])
    }

    @Test(arguments: ["addedTools", "removedTools"])
    func rejectsMissingInactiveAndProviderTools(_ key: String) throws {
        let messages = [system("", options: .object([key: ["search"]])), user]
        for tools: [String: JSONValue] in [[:], ["search": ["type": "provider", "id": "google.google_search"]]] {
            #expect(throws: AIError.self) { try prepared(messages, tools: tools) }
        }
        #expect(throws: AIError.self) {
            try prepared(messages, tools: ["search": ["inputSchema": ["type": "object"]]], choice: ["type": "none"])
        }
    }

    @Test func rejectsInvalidUpdatePlacementAndUnsupportedEndpoints() throws {
        let update = AIMessage.system("Use Spanish")
        let result = AIMessage.toolResult(.init(toolCallID: "call", toolName: "test", result: "result"))
        let invalid: [[AIMessage]] = [
            [user, update], [user, update, assistant], [user, update, result],
            [user, .system(""), user], [user, update, .init(role: .user, content: [])]
        ]
        for messages in invalid {
            #expect(throws: AIError.self) { try prepared(messages) }
        }
        #expect(throws: AIError.self) { try prepared([user, update, user], modelID: "gemini-2.5-flash") }
        #expect(throws: AIError.self) { try prepared([user, update, user], agent: "deep-research") }
    }

    @Test func valueLessObjectPathsCloseContainersAndPreserveEmptyObjects() {
        let arguments: [JSONValue] = [
            ["jsonPath": "$.destination.to", "stringValue": "board", "willContinue": true],
            ["jsonPath": "$.destination.to", "stringValue": ""], ["jsonPath": "$.destination{}"],
            ["jsonPath": "$.items[0].name", "stringValue": "a", "willContinue": true],
            ["jsonPath": "$.items[0].name", "stringValue": ""], ["jsonPath": "$.items[0]{}"],
            ["jsonPath": "$.options{}"], ["jsonPath": "$.prompt", "stringValue": "a fox", "willContinue": true],
            ["jsonPath": "$.prompt", "stringValue": ""]
        ]
        #expect(accumulate(arguments) == #"{"destination":{"to":"board"},"items":[{"name":"a"}],"options":{},"prompt":"a fox"}"#)
        #expect(accumulate([
            ["jsonPath": "$.nested.empty{}"], ["jsonPath": "$.nested{}"],
            ["jsonPath": "$.items[0]{}"], ["jsonPath": "$.items[1]{}"], ["jsonPath": "$.items[]"]
        ]) == #"{"nested":{"empty":{}},"items":[{},{}]}"#)
        #expect(accumulate([["jsonPath": "$.key{}", "stringValue": "a"]]) == #"{"key{}":"a"}"#)
    }

    private func accumulate(_ values: [JSONValue]) -> String {
        var accumulator = GoogleJSONResponseArgumentAccumulator()
        var text = ""
        for value in values { text += accumulator.apply([value]) }
        text += accumulator.finish()
        #expect(text == accumulator.jsonText)
        return text
    }

    private func system(_ text: String, options: JSONValue) -> AIMessage {
        .init(role: .system, content: [.text(text)], providerMetadata: ["google": options])
    }

    private func prepared(
        _ messages: [AIMessage],
        options: [String: JSONValue] = [:],
        tools: [String: JSONValue] = [:],
        choice: JSONValue? = nil,
        modelID: String? = nil,
        agent: String? = nil
    ) throws -> GoogleInteractionsPreparedCall {
        try googleInteractionsPreparedCall(
            for: .init(messages: messages, tools: tools, toolChoice: choice, providerOptions: options),
            modelID: modelID ?? model, agent: agent, stream: false
        )
    }
}
