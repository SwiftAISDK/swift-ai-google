import Foundation
import Testing
import SwiftAIProvider
import SwiftAITransport
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.128 convert-to-google-interactions-input.test.ts and
// google-interactions-language-model.test.ts, 0411a13df36b20bf6c67c82c1056e99d0e48257b.
@Suite struct GoogleInteractionsToolResultUpstreamTests {
    @Test func mapsTextToolResultToTopLevelInput() throws {
        let call = AIToolCall(id: "call_abc", name: "getWeather", arguments: #"{"location":"NYC"}"#)
        let result = AIToolResult(toolCallID: call.id, toolName: call.name, result: .null, modelOutput: ["type": "text", "value": "It is sunny."])
        let messages: [AIMessage] = [.user("What is the weather?"), .assistant(toolCalls: [call]), .toolResult(result)]
        let body = try prepared(messages).body
        let expected: JSONValue = [
            ["type": "user_input", "content": [["type": "text", "text": "What is the weather?"]]],
            ["type": "function_call", "id": "call_abc", "name": "getWeather", "arguments": ["location": "NYC"]],
            ["type": "function_result", "call_id": "call_abc", "name": "getWeather", "result": "It is sunny."]
        ]
        #expect(body["input"] == expected)
    }

    @Test func serializesJSONToolResultToAString() throws {
        let output: JSONValue = ["type": "json", "value": ["temperature": 72, "condition": "sunny"]]
        let result = try finalResult(toolName: "getWeather", output: output)
        // JSONValue dictionaries use a stable key sort for provider strings.
        #expect(result.body["input"]?[2]?["result"]?.stringValue == #"{"condition":"sunny","temperature":72}"#)
    }

    @Test func marksErrorTextResultWithoutChangingItsText() throws {
        let output: JSONValue = ["type": "error-text", "value": "API timeout"]
        let result = try finalResult(toolName: "getWeather", output: output)
        #expect(result.body["input"]?[2] == [
            "type": "function_result", "call_id": "call_x", "name": "getWeather", "is_error": true, "result": "API timeout"
        ])
    }

    @Test func preservesTextAndImageInsideTheArrayResult() throws {
        let image = googleInspectionToolFile(mimeType: "image/png", source: ["type": "data", "data": "AQID"])
        let output: JSONValue = ["type": "content", "value": [["type": "text", "text": "Here is the result:"], image]]
        let result = try finalResult(toolName: "lookup", output: output)
        let expected: JSONValue = [
            "type": "function_result", "call_id": "call_x", "name": "lookup",
            "result": [
                ["type": "text", "text": "Here is the result:"],
                ["type": "image", "data": "AQID", "mime_type": "image/png"]
            ]
        ]
        #expect(result.body["input"]?[2] == expected)
    }

    @Test func keepsTheDocumentInsideItsTopLevelFunctionResult() throws {
        let file = googleInspectionToolFile(mimeType: "application/pdf", source: ["type": "data", "data": "AQID"])
        let result = try finalResult(toolName: "lookup", output: ["type": "content", "value": [file]])
        #expect(result.warnings.isEmpty)
        #expect(result.body["input"]?[2] == [
            "type": "function_result", "call_id": "call_x", "name": "lookup",
            "result": [["type": "document", "data": "AQID", "mime_type": "application/pdf"]]
        ])
    }

    @Test(arguments: [false, true])
    func preservesMixedFilesWithToolResultCompaction(_ compact: Bool) throws {
        let uri = "https://generativelanguage.googleapis.com/v1beta/files/report"
        let firstCall = AIToolCall(
            id: "first-call", name: "viewFile", arguments: "{}",
            providerMetadata: ["google": ["interactionId": "stored-interaction"]]
        )
        let secondCall = AIToolCall(id: "second-call", name: "viewFile", arguments: "{}")
        let pdf = googleInspectionToolFile(
            mimeType: "application/pdf", source: ["type": "data", "data": "AQID"],
            options: ["resolution": "high", "processing": ["type": "static", "pageOptions": ["startPage": 1, "endPage": 1]]]
        )
        let image = googleInspectionToolFile(mimeType: "image/png", source: ["type": "data", "data": "BAUG"])
        let audio = googleInspectionToolFile(
            mimeType: "audio/mpeg", source: ["type": "reference", "reference": ["google": .string(uri)]],
            options: ["processing": ["type": "static", "startOffset": 0, "endOffset": 10]]
        )
        let video = googleInspectionToolFile(mimeType: "video/mp4", source: ["type": "url", "url": .string(uri)])
        let firstResult = googleInspectionToolResult(
            callID: firstCall.id, toolName: firstCall.name, parts: [["type": "text", "text": "First selection"], pdf, image, audio, video],
            signature: "first-signature"
        )
        let secondPDF = googleInspectionToolFile(
            mimeType: "application/pdf", source: ["type": "reference", "reference": ["google": .string(uri)]],
            options: ["processing": ["type": "static", "pageOptions": ["startPage": 2, "endPage": 2]]]
        )
        let secondResult = googleInspectionToolResult(
            callID: secondCall.id, toolName: secondCall.name, parts: [secondPDF], signature: "second-signature"
        )
        let messages: [AIMessage] = [.assistant(toolCalls: [firstCall]), .assistant(toolCalls: [secondCall]), .toolResponses(toolResults: [firstResult, secondResult])]
        let options: [String: JSONValue] = compact ? ["google": ["previousInteractionId": "stored-interaction"]] : [:]
        let result = try prepared(messages, options: options)
        let firstWireParts: [JSONValue] = [
            ["type": "text", "text": "First selection"],
            [
                "type": "document", "data": "AQID", "mime_type": "application/pdf", "resolution": "high",
                "processing": ["type": "static", "page_options": ["start_page": 1, "end_page": 1]]
            ],
            ["type": "image", "data": "BAUG", "mime_type": "image/png"],
            [
                "type": "audio", "uri": .string(uri), "mime_type": "audio/mpeg",
                "processing": ["type": "static", "start_offset": "0s", "end_offset": "10s"]
            ],
            ["type": "video", "uri": .string(uri), "mime_type": "video/mp4"]
        ]
        let firstWire: JSONValue = [
            "type": "function_result", "call_id": "first-call", "name": "viewFile",
            "signature": "first-signature", "result": .array(firstWireParts)
        ]
        let secondWire: JSONValue = [
            "type": "function_result", "call_id": "second-call", "name": "viewFile", "signature": "second-signature",
            "result": [[
                "type": "document", "uri": .string(uri), "mime_type": "application/pdf",
                "processing": ["type": "static", "page_options": ["start_page": 2, "end_page": 2]]
            ]]
        ]
        let actual = result.body["input"]?.arrayValue?.filter { $0["type"] == "function_result" }
        #expect(actual == (compact ? [secondWire] : [firstWire, secondWire]))
        #expect(result.warnings.isEmpty)
    }

    @Test func sendsSecondToolTurnAsTopLevelResult() async throws {
        let fixture = try #require(Bundle.module.url(forResource: "interactions-tool-call-step2", withExtension: "json"))
        let response = AIHTTPResponse(statusCode: 200, headers: ["content-type": "application/json"], body: try Data(contentsOf: fixture))
        let transport = RecordingTransport(response: response)
        let provider = try AIProviders.google(configuration: .init(apiKey: "test-key", transport: transport))
        let call = AIToolCall(id: "r7b1dyif", name: "getWeather", arguments: #"{"location":"San Francisco"}"#)
        let output: JSONValue = ["type": "json", "value": ["location": "San Francisco", "condition": "sunny", "temperature": 16]]
        let result = AIToolResult(toolCallID: call.id, toolName: call.name, result: .null, modelOutput: output)
        let weatherSchema: JSONValue = [
            "type": "object", "required": ["location"],
            "properties": ["location": ["description": "The location to get the weather for", "type": "string"]]
        ]
        let weatherTool: JSONValue = ["description": "Get the current weather in a location", "inputSchema": weatherSchema]
        let messages: [AIMessage] = [
            .user("What is the weather in San Francisco right now?"),
            .init(role: .assistant, content: [.reasoning("", providerMetadata: ["google": ["signature": "sig-abc"]]), .toolCall(call)]),
            .toolResult(result)
        ]
        let model = provider.interactionsModel("gemini-2.5-flash")
        _ = try await model.generate(.init(messages: messages, tools: ["getWeather": weatherTool]))
        let actual = try decodeJSONBody(try #require((await transport.requests()).first?.body))
        let expectedSteps: [JSONValue] = [
            ["type": "user_input", "content": [["type": "text", "text": "What is the weather in San Francisco right now?"]]],
            ["type": "thought", "signature": "sig-abc"],
            ["type": "function_call", "id": "r7b1dyif", "name": "getWeather", "arguments": ["location": "San Francisco"]],
            ["type": "function_result", "call_id": "r7b1dyif", "name": "getWeather", "result": #"{"condition":"sunny","location":"San Francisco","temperature":16}"#]
        ]
        let expectedTool: JSONValue = [
            "type": "function", "name": "getWeather", "description": "Get the current weather in a location",
            "parameters": weatherSchema
        ]
        #expect(actual == .object(["input": .array(expectedSteps), "model": "gemini-2.5-flash", "tools": [expectedTool]]))
    }

    private func finalResult(toolName: String, output: JSONValue) throws -> GoogleInteractionsPreparedCall {
        let call = AIToolCall(id: "call_x", name: toolName, arguments: "{}")
        let result = AIToolResult(toolCallID: call.id, toolName: call.name, result: .null, modelOutput: output)
        return try prepared([.user("q"), .assistant(toolCalls: [call]), .toolResult(result)])
    }

    private func prepared(_ messages: [AIMessage], options: [String: JSONValue] = [:]) throws -> GoogleInteractionsPreparedCall {
        try googleInteractionsPreparedCall(for: .init(messages: messages, providerOptions: options), modelID: "gemini-2.5-flash", agent: nil, stream: false)
    }
}
