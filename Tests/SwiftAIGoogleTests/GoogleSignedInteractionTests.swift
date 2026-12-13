import Foundation
import Testing
import SwiftAIProvider
import SwiftAITransport
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.139. Each table retains both the original inputs and
// the expected steps or parts from the corresponding Interactions test.
@Suite struct GoogleSignedInteractionTests {
    private func rows(_ name: String) throws -> [JSONValue] {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode([JSONValue].self, from: Data(contentsOf: url))
    }

    private func part(_ raw: JSONValue) throws -> AIContentPart {
        let metadata = raw["providerOptions"]?.objectValue ?? [:]
        let id = raw["toolCallId"]?.stringValue ?? ""
        let name = raw["toolName"]?.stringValue ?? ""
        switch raw["type"]?.stringValue {
        case "text": return .text(try #require(raw["text"]?.stringValue))
        case "file":
            let data = try #require(Data(base64Encoded: raw["data"]?["data"]?.stringValue ?? ""))
            return .file(mimeType: try #require(raw["mediaType"]?.stringValue), data: data, providerMetadata: metadata)
        case "tool-call":
            return .toolCall(.init(id: id, name: name, arguments: try #require(googleJSONString(raw["input"] ?? [:])),
                                   providerExecuted: raw["providerExecuted"] == true, providerMetadata: metadata))
        case "tool-result":
            return .toolResult(.init(toolCallID: id, toolName: name, result: .null, modelOutput: raw["output"], providerMetadata: metadata))
        default: throw AIError.invalidArgument(argument: "fixture", message: "Unexpected prompt part")
        }
    }

    @Test func replaysBuiltinsAndClientFunctions() throws {
        let examples = try rows("convert-to-google-interactions-input")
        #expect(examples.count == 5)
        for row in examples {
            let title = try #require(row["title"]?.stringValue)
            let prompt = try #require(row["prompt"]?.arrayValue)
            let messages = try prompt.map { message in
                let role = try #require(MessageRole(rawValue: message["role"]?.stringValue ?? ""))
                return AIMessage(role: role, content: try (message["content"]?.arrayValue ?? []).map(part))
            }
            let prepared = try googleInteractionsPreparedCall(for: .init(messages: messages), modelID: "gemini-4-hydrogen", agent: nil, stream: false)
            #expect(prepared.body["input"] == row["input"], "\(title)")
            let warnings = (row["warnings"]?.arrayValue ?? []).map {
                AIWarning(type: $0["type"]?.stringValue ?? "", message: $0["message"]?.stringValue)
            }
            #expect(prepared.warnings == warnings, "\(title)")
        }
    }

    private func fields(_ call: AIToolCall) -> JSONValue {
        var fields: [String: JSONValue] = [
            "type": "tool-call", "toolName": .string(call.name), "toolCallId": .string(call.id),
            "input": .string(call.arguments), "providerExecuted": .bool(call.providerExecuted)
        ]
        if !call.providerMetadata.isEmpty { fields["providerMetadata"] = .object(call.providerMetadata) }
        return .object(fields)
    }

    private func fields(_ result: AIToolResult) -> JSONValue {
        #expect(result.providerExecuted)
        var fields: [String: JSONValue] = [
            "type": "tool-result", "toolName": .string(result.toolName), "toolCallId": .string(result.toolCallID), "result": result.result
        ]
        if !result.providerMetadata.isEmpty { fields["providerMetadata"] = .object(result.providerMetadata) }
        if result.isError { fields["isError"] = true }
        return .object(fields)
    }

    @Test func parsesSignedAndUnsignedOutputs() throws {
        let examples = try rows("parse-google-interactions-outputs")
        #expect(examples.count == 2)
        for row in examples {
            let parsed = googleInteractionsParsedOutput(from: try #require(row["response"]))
            let actual = parsed.content.compactMap { part -> JSONValue? in
                switch part {
                case let .toolCall(call): fields(call)
                case let .toolResult(result): fields(result)
                case .source: nil
                default: .null
                }
            }
            #expect(.array(actual) == row["parts"])
        }
    }

    @Test func mergesSignedStreamSteps() throws {
        let examples = try rows("build-google-interactions-stream-transform")
        #expect(examples.count == 2)
        for row in examples {
            var stream = GoogleInteractionsStreamingContent()
            var id: String?
            var count = 0
            var keys = Set<String>()
            var parts: [LanguageStreamPart] = []
            for event in try #require(row["events"]?.arrayValue) {
                id = event["interaction"]?["id"]?.stringValue ?? id
                let index = event["index"]?.intValue
                switch event["event_type"]?.stringValue {
                case "step.start": parts += stream.start(event["step"], index: index, interactionID: id)
                case "step.delta": parts += stream.delta(try #require(event["delta"]), index: index, interactionID: id)
                case "step.stop": parts += stream.stop(index: index, sourceCounter: &count, emittedSourceKeys: &keys)
                default: break
                }
            }
            let actual = parts.compactMap { part -> JSONValue? in
                switch part {
                case let .toolCall(call): fields(call)
                case let .toolResult(result): fields(result)
                default: nil
                }
            }
            #expect(.array(actual) == row["parts"])
        }
    }

    // google-tools.test.ts. Swift decodes provider inputs as open JSON objects.
    @Test func preservesProviderToolInputs() throws {
        let cases: [(String, JSONValue)] = [
            ("google_search", ["queries": ["zod npm latest"], "extra": "kept"]),
            ("url_context", ["urls": ["https://example.com"]]),
            ("google_maps", ["queries": ["coffee near me"]]),
            ("file_search", ["query": "quarterly report"]),
            ("mcp_server_tool", ["ticketId": "T-123"])
        ]
        for (name, args) in cases {
            let step: JSONValue = ["type": .string(name + "_call"), "id": "call", "arguments": args]
            let parsed = googleInteractionsParsedOutput(from: ["steps": [step]])
            guard case let .toolCall(call) = parsed.content.first else { Issue.record("Missing \(name)"); continue }
            #expect(call.name == name)
            #expect(try decodeJSONBody(Data(call.arguments.utf8)) == args)
            #expect(call.rawValue?["arguments"] == args)
        }
    }
}
