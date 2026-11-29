import Testing
import SwiftAIProvider
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.128 convert-to-google-messages.test.ts, 0411a13df36b20bf6c67c82c1056e99d0e48257b.
@Suite struct GoogleGenerateContentPromptCurrentReleaseTests {
    @Test func keepsGemmaSystemInstructionWireContract() throws {
        let single = try convert([.system("You are a helpful assistant."), .user("Hello")], modelID: "gemma-3-27b-it")
        #expect(single.contents == [["role": "user", "parts": [["text": "You are a helpful assistant.\n\n"], ["text": "Hello"]]]])
        #expect(single.systemInstruction == nil)

        let multiple = try convert([.system("You are helpful."), .system("Be concise."), .user("Hi")], modelID: "gemma-3-27b-it")
        #expect(multiple.contents == [["role": "user", "parts": [["text": "You are helpful.\n\nBe concise.\n\n"], ["text": "Hi"]]]])
        #expect(multiple.systemInstruction == nil)

        let gemini = try convert([.system("You are helpful."), .user("Hello")], modelID: "gemini-2.5-flash")
        #expect(gemini.contents == [["role": "user", "parts": [["text": "Hello"]]]])
        #expect(gemini.systemInstruction == ["parts": [["text": "You are helpful."]]])

        let gemmaSystemOnly = try convert([.system("You are helpful.")], modelID: "gemma-3-27b-it")
        #expect(gemmaSystemOnly.contents.isEmpty)
        #expect(gemmaSystemOnly.systemInstruction == nil)
    }

    @Test(arguments: [true, false])
    func injectsSentinelOnlyForModelsRequiringMissingThoughtSignatures(_ requiresSignature: Bool) throws {
        let call = weatherCall(id: "tc_1", location: "SF")
        let tool = AIToolResult(
            toolCallID: call.id, toolName: call.name, result: .null,
            modelOutput: ["type": "json", "value": ["temperature": 72]]
        )
        let prompt: [AIMessage] = [.user("hi"), .assistant(toolCalls: [call]), .toolResult(tool)]
        let result = try convert(prompt, modelID: requiresSignature ? "gemini-3.7-flash" : "gemini-2.5-flash")
        #expect(result.contents[1]["parts"]?[0]?["functionCall"] == ["id": "tc_1", "name": "weather", "args": ["location": "SF"]])
        #expect(result.contents[1]["parts"]?[0]?["thoughtSignature"] == (requiresSignature ? .string(googleSkipThoughtSignatureValidator) : nil))
        #expect(result.warnings.count == (requiresSignature ? 1 : 0))
        if requiresSignature {
            #expect(result.warnings.first?.type == "other")
            #expect(result.warnings.first?.message?.contains("skip_thought_signature_validator") == true)
            #expect(result.warnings.first?.message?.contains("\u{60}weather\u{60}") == true)
        }
    }

    @Test func preservesUnsignedParallelCallsAfterVertexSignature() throws {
        let cities = [("tc_paris", "Paris"), ("tc_tokyo", "Tokyo"), ("tc_new_york", "New York")]
        let calls = cities.map { id, city in
            AIToolCall(
                id: id, name: "get_weather", arguments: #"{"city":"\#(city)"}"#,
                providerMetadata: city == "Paris" ? ["vertex": ["thoughtSignature": "parallel_batch_signature"]] : [:]
            )
        }
        let result = try convert([.assistant(toolCalls: calls)], namespaces: ["googleVertex", "vertex"])
        let expected: [JSONValue] = [
            ["functionCall": ["id": "tc_paris", "name": "get_weather", "args": ["city": "Paris"]], "thoughtSignature": "parallel_batch_signature"],
            ["functionCall": ["id": "tc_tokyo", "name": "get_weather", "args": ["city": "Tokyo"]]],
            ["functionCall": ["id": "tc_new_york", "name": "get_weather", "args": ["city": "New York"]]]
        ]
        #expect(result.contents[0]["parts"] == .array(expected))
        #expect(result.warnings.isEmpty)
    }

    @Test func preservesUnsignedParallelCallAfterText() throws {
        let signed = weatherCall(id: "tc_signed", location: "SF", metadata: ["google": ["thoughtSignature": "signed_batch"]])
        let unsigned = weatherCall(id: "tc_unsigned", location: "NYC")
        let prompt = [AIMessage(role: .assistant, content: [
            .toolCall(signed), .text("Checking another city in the same response."), .toolCall(unsigned)
        ])]
        let result = try convert(prompt)
        #expect(result.contents[0]["parts"]?[2] == ["functionCall": ["id": "tc_unsigned", "name": "weather", "args": ["location": "NYC"]]])
        #expect(result.warnings.isEmpty)
    }

    @Test func preservesUnsignedParallelCallAfterServerToolParts() throws {
        let signed = weatherCall(id: "signed_function_call", location: "SF", metadata: ["google": ["thoughtSignature": "function_signature"]])
        let server = serverCall("server_call_signature")
        let serverOutput = AIToolResult(
            toolCallID: server.id, toolName: server.name, result: ["type": "json", "value": ["results": []]],
            providerMetadata: serverMetadata("server_response_signature")
        )
        let unsigned = weatherCall(id: "unsigned_function_call", location: "NYC")
        let prompt = [AIMessage(role: .assistant, content: [.toolCall(signed), .toolCall(server), .toolResult(serverOutput), .toolCall(unsigned)])]
        let result = try convert(prompt)
        #expect(result.contents[0]["parts"]?[3] == [
            "functionCall": ["id": "unsigned_function_call", "name": "weather", "args": ["location": "NYC"]]
        ])
        #expect(result.warnings.isEmpty)
    }

    @Test func signedServerToolDoesNotSatisfyTheFunctionSignatureRequirement() throws {
        let result = try convert([.assistant(toolCalls: [serverCall("server_signature"), weatherCall(id: "function_call", location: "NYC")])])
        let expected: [JSONValue] = [
            ["toolCall": ["toolType": "GOOGLE_SEARCH_WEB", "args": ["query": "weather"], "id": "server_call"], "thoughtSignature": "server_signature"],
            ["functionCall": ["id": "function_call", "name": "weather", "args": ["location": "NYC"]], "thoughtSignature": .string(googleSkipThoughtSignatureValidator)]
        ]
        #expect(result.contents[0]["parts"] == .array(expected))
        #expect(result.warnings.count == 1)
        #expect(result.warnings.first?.message?.contains("\u{60}weather\u{60}") == true)
    }

    @Test(arguments: [
        ("google", "real_sig", ["google"]),
        ("vertex", "vertex_sig", ["googleVertex", "vertex"]),
        ("googleVertex", "google_vertex_sig", ["google"])
    ])
    func retainsRealSignatureUnderEveryNamespace(namespace: String, signature: String, namespaces: [String]) throws {
        let call = weatherCall(id: "tc_1", location: "SF", metadata: [namespace: ["thoughtSignature": .string(signature)]])
        let result = try convert([.user("hi"), .assistant(toolCalls: [call])], namespaces: namespaces)
        #expect(result.contents[1]["parts"]?[0]?["thoughtSignature"] == .string(signature))
        #expect(result.warnings.isEmpty)
    }

    @Test func reportsAllMissingSignaturesInOneRequestWarning() throws {
        let first = weatherCall(id: "tc_1", location: "SF")
        let second = weatherCall(id: "tc_2", location: "NYC")
        let third = AIToolCall(id: "tc_3", name: "search", arguments: #"{"query":"q"}"#)
        let result = try convert([.user("hi"), .assistant(toolCalls: [first, second, third])])
        #expect(result.warnings.count == 1)
        let message = try #require(result.warnings.first?.message)
        #expect(message.contains("3 "))
        #expect(message.contains("\u{60}weather\u{60}"))
        #expect(message.contains("\u{60}search\u{60}"))
    }

    @Test func preservesCodeExecutionPartsAlongsideAFunctionCall() throws {
        let code = AIToolCall(
            id: "code-call-1", name: "code_execution",
            arguments: #"{"language":"PYTHON","code":"print(17 * 19)"}"#, providerExecuted: true
        )
        let function = AIToolCall(
            id: "function-call-1", name: "listItems", arguments: "{}",
            providerMetadata: ["google": ["thoughtSignature": "function-signature"]]
        )
        let codeOutput = AIToolResult(
            toolCallID: code.id, toolName: code.name, result: .null,
            modelOutput: ["type": "json", "value": ["outcome": "OUTCOME_OK", "output": "323\n"]]
        )
        let toolOutput = AIToolResult(
            toolCallID: function.id, toolName: function.name, result: .null,
            modelOutput: ["type": "json", "value": ["items": ["a", "b"]]]
        )
        let result = try convert([.init(role: .assistant, content: [.toolCall(code), .toolCall(function), .toolResult(codeOutput)]), .toolResult(toolOutput)])
        let expected: [JSONValue] = [
            ["role": "model", "parts": [
                ["executableCode": ["language": "PYTHON", "code": "print(17 * 19)"]],
                ["functionCall": ["id": "function-call-1", "name": "listItems", "args": [:]], "thoughtSignature": "function-signature"],
                ["codeExecutionResult": ["outcome": "OUTCOME_OK", "output": "323\n"]]
            ]],
            ["role": "user", "parts": [["functionResponse": [
                "id": "function-call-1", "name": "listItems", "response": ["name": "listItems", "content": ["items": ["a", "b"]]]
            ]]]]
        ]
        #expect(result.contents == expected)
    }

    private func convert(_ prompt: [AIMessage], modelID: String = "gemini-3.7-flash", namespaces: [String] = ["google"]) throws
        -> (contents: [JSONValue], systemInstruction: JSONValue?, warnings: [AIWarning]) {
        var warnings: [AIWarning] = []
        let result = try googleGenerateContentPrompt(prompt, options: .init(modelID: modelID, providerOptionsNames: namespaces), warnings: &warnings)
        return (result.contents, result.systemInstruction, warnings)
    }

    private func weatherCall(id: String, location: String, metadata: [String: JSONValue] = [:]) -> AIToolCall {
        AIToolCall(id: id, name: "weather", arguments: #"{"location":"\#(location)"}"#, providerMetadata: metadata)
    }

    private func serverCall(_ signature: String) -> AIToolCall {
        AIToolCall(id: "server_call", name: "server:GOOGLE_SEARCH_WEB", arguments: #"{"query":"weather"}"#, providerMetadata: serverMetadata(signature))
    }

    private func serverMetadata(_ signature: String) -> [String: JSONValue] {
        ["google": ["serverToolCallId": "server_call", "serverToolType": "GOOGLE_SEARCH_WEB", "thoughtSignature": .string(signature)]]
    }
}
