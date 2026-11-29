import Foundation
import Testing
import SwiftAIProvider
import SwiftAIProviderUtilities
import SwiftAITransport
@testable import SwiftAIGoogle

// @ai-sdk/google 4.0.128 google-file-inspection.test.ts, 0411a13df36b20bf6c67c82c1056e99d0e48257b.
@Suite struct GoogleFileInspectionUpstreamTests {
    @Test(arguments: googleInspectionCases, GoogleInspectionSource.allCases)
    func serializesGenerateContentMetadata(_ fixture: GoogleInspectionFixture, _ source: GoogleInspectionSource) throws {
        for isToolResult in [false, true] {
            let prompt = source.prompt(mimeType: fixture.mimeType, options: fixture.generateOptions.jsonValue, isToolResult: isToolResult)
            var expected = fixture.generateExpected
            if source.isInline {
                expected["inlineData"] = ["mimeType": .string(fixture.mimeType), "data": "AQID"]
            } else {
                expected["fileData"] = ["mimeType": .string(fixture.mimeType), "fileUri": .string(googleInspectionURI)]
            }
            var warnings: [AIWarning] = []
            let converted = try googleGenerateContentPrompt(
                prompt, options: .init(modelID: "gemini-4-hydrogen"), warnings: &warnings
            )
            let part = JSONValue.object(expected)
            let expectedPart: JSONValue = isToolResult ? [
                "functionResponse": [
                    "id": "call-1", "name": "view_file",
                    "response": ["name": "view_file", "content": "Tool executed successfully."],
                    "parts": [part]
                ]
            ] : part
            #expect(converted.contents[0]["parts"]?[0] == expectedPart)
        }
    }

    @Test(arguments: googleInspectionCases, GoogleInspectionSource.allCases)
    func serializesInteractionsMetadata(_ fixture: GoogleInspectionFixture, _ source: GoogleInspectionSource) throws {
        for isToolResult in [false, true] {
            let prompt = source.prompt(mimeType: fixture.mimeType, options: fixture.interactionsOptions.jsonValue, isToolResult: isToolResult)
            let prepared = try googleInteractionsPreparedCall(
                for: .init(messages: prompt), modelID: "gemini-4-hydrogen", agent: nil, stream: false
            )
            let file = fixture.interactionsWireFile(source: source)
            let step: JSONValue = isToolResult
                ? ["type": "function_result", "call_id": "call-1", "name": "view_file", "result": [file]]
                : ["type": "user_input", "content": [file]]
            #expect(prepared.body["input"] == [step])
            #expect(prepared.warnings.isEmpty)
        }
    }

    @Test func keepsMultipleSelectionsOfTheSameWorkbookSeparate() throws {
        let fixture = googleInspectionCases[3]
        let fileParts: [AIContentPart] = [1, 3].map { index in
            let options = GoogleInteractionsFileOptions(processing: .selection(.init(spreadsheetOptions: .init(sheetIndex: index))))
            return .providerReference(mimeType: fixture.mimeType, reference: ["google": googleInspectionURI], providerMetadata: ["google": options.jsonValue])
        }
        let prepared = try googleInteractionsPreparedCall(
            for: .init(messages: [.init(role: .user, content: fileParts)]),
            modelID: "gemini-4-hydrogen", agent: nil, stream: false
        )
        let expected: [JSONValue] = [1, 3].map { index in
            [
                "type": "document", "uri": .string(googleInspectionURI), "mime_type": .string(fixture.mimeType),
                "processing": ["type": "static", "spreadsheet_options": ["sheet_index": .number(Double(index))]]
            ]
        }
        #expect(prepared.body["input"] == [["type": "user_input", "content": .array(expected)]])
    }

    @Test func perFileResolutionOverridesCallDefault() throws {
        let options = GoogleInteractionsFileOptions(resolution: .high)
        let prompt = GoogleInspectionSource.base64.prompt(mimeType: "application/pdf", options: options.jsonValue, isToolResult: false)
        let request = LanguageModelRequest(messages: prompt, providerOptions: ["google": ["mediaResolution": "low"]])
        let prepared = try googleInteractionsPreparedCall(for: request, modelID: "gemini-4-hydrogen", agent: nil, stream: false)
        #expect(prepared.body["input"] == [[
            "type": "user_input",
            "content": [["type": "document", "data": "AQID", "mime_type": "application/pdf", "resolution": "high"]]
        ]])
    }

    @Test func rejectsGenerateContentToolReferenceWithoutAMediaSubtype() throws {
        let prompt = GoogleInspectionSource.reference.prompt(mimeType: "application", options: [:], isToolResult: true)
        var warnings: [AIWarning] = []
        #expect(throws: AIError.self) {
            _ = try googleGenerateContentPrompt(prompt, options: .init(modelID: "gemini-4-hydrogen"), warnings: &warnings)
        }
    }

    @Test(arguments: [
        ["resolution": "ultra_high"],
        ["processing": ["pageOptions": ["startPage": 3]]],
        ["processing": ["type": "static", "spreadsheetOptions": [["sheetIndex": 1]]]],
        ["processing": ["type": "static", "pageOptions": ["startPage": 0]]]
    ] as [JSONValue])
    func rejectsMalformedInspectionBeforeSendingWholeFile(_ options: JSONValue) async throws {
        let transport = RecordingTransport(response: try weeklyInteractionsJSONResponse())
        let provider = try AIProviders.google(configuration: .init(apiKey: "test-key", transport: transport))
        let prompt = GoogleInspectionSource.base64.prompt(mimeType: "application/pdf", options: options, isToolResult: false)
        await #expect(throws: AIError.self) {
            _ = try await provider.interactionsModel("gemini-4-hydrogen").generate(.init(messages: prompt))
        }
        #expect(await transport.requests().isEmpty)
    }

    @Test(arguments: [false, true], [false, true])
    func sendsInspectionFieldsToV1Beta(interactions: Bool, streaming: Bool) async throws {
        let modelID = "gemini-4-hydrogen"
        let fixture = googleInspectionCases[0]
        let generateResponse = #"{"candidates":[{"content":{"role":"model","parts":[{"text":"ok"}]},"finishReason":"STOP"}]}"#
        let response: AIHTTPResponse
        if interactions {
            response = try streaming ? weeklyInteractionsStreamResponse() : weeklyInteractionsJSONResponse()
        } else {
            response = streaming ? sseResponse("data: \(generateResponse)") : jsonResponse(generateResponse)
        }
        let transport = RecordingTransport(response: response)
        let provider = try AIProviders.google(configuration: .init(apiKey: "test-key", transport: transport))
        let model = try interactions ? provider.interactionsModel(modelID) : provider.languageModel(modelID)
        let options = interactions ? fixture.interactionsOptions.jsonValue : fixture.generateOptions.jsonValue
        let prompt = GoogleInspectionSource.reference.prompt(mimeType: fixture.mimeType, options: options, isToolResult: true)
        let request = LanguageModelRequest(messages: prompt)
        if streaming {
            var parts: [LanguageStreamPart] = []
            for try await part in model.stream(request) { parts.append(part) }
            #expect(!parts.contains { if case .error = $0 { return true }; return false })
            #expect(parts.contains { if case .finishMetadata = $0 { return true }; return false })
        } else {
            let result = try await model.generate(request)
            #expect(result.content.contains { if case .text = $0 { return true }; return false })
        }
        let sent = try #require((await transport.requests()).first)
        let body = try decodeJSONBody(try #require(sent.body))
        #expect(sent.url.path.contains("/v1beta/"))
        if interactions {
            #expect(body["model"] == .string(modelID))
            let file = fixture.interactionsWireFile(source: .reference)
            let step: JSONValue = ["type": "function_result", "call_id": "call-1", "name": "view_file", "result": [file]]
            #expect(body["input"] == [step])
        } else {
            let action = streaming ? "streamGenerateContent" : "generateContent"
            #expect(sent.url.path.contains("/models/\(modelID):\(action)"))
            var file = fixture.generateExpected
            file["fileData"] = ["fileUri": .string(googleInspectionURI), "mimeType": "application/pdf"]
            #expect(body["contents"]?[0]?["parts"]?[0]?["functionResponse"]?["parts"]?[0] == .object(file))
        }
        #expect(model.supportedURLs["*"]?.contains { $0.test(googleInspectionURI) } == true)
    }
}

private let googleInspectionURI = "https://generativelanguage.googleapis.com/v1beta/files/inspection"

enum GoogleInspectionSource: CaseIterable, Sendable {
    case bytes, base64, uploadedURL, reference

    var isInline: Bool { self == .bytes || self == .base64 }

    func prompt(mimeType: String, options: JSONValue, isToolResult: Bool) -> [AIMessage] {
        if isToolResult {
            let source: JSONValue
            switch self {
            case .bytes, .base64:
                // The Swift JSONValue tool envelope carries Foundation bytes as base64.
                source = ["type": "data", "data": .string(Data([1, 2, 3]).base64EncodedString())]
            case .uploadedURL: source = ["type": "url", "url": .string(googleInspectionURI)]
            case .reference: source = ["type": "reference", "reference": ["google": .string(googleInspectionURI)]]
            }
            let file = googleInspectionToolFile(mimeType: mimeType, source: source, options: options)
            return [.toolResult(googleInspectionToolResult(callID: "call-1", toolName: "view_file", parts: [file]))]
        }
        let metadata = ["google": options]
        let file: AIContentPart
        switch self {
        case .bytes: file = .data(mimeType: mimeType, data: Data([1, 2, 3]), providerMetadata: metadata)
        case .base64: file = .file(mimeType: mimeType, data: Data(base64Encoded: "AQID")!, providerMetadata: metadata)
        case .uploadedURL, .reference:
            // MIME-bearing uploaded URLs are represented as native Google references.
            file = .providerReference(mimeType: mimeType, reference: ["google": googleInspectionURI], providerMetadata: metadata)
        }
        return [.init(role: .user, content: [file])]
    }
}

func googleInspectionToolFile(mimeType: String, source: JSONValue, options: JSONValue? = nil) -> JSONValue {
    var file: [String: JSONValue] = ["type": "file", "mediaType": .string(mimeType), "data": source]
    file["providerOptions"] = options.map { .object(["google": $0]) }
    return .object(file)
}

func googleInspectionToolResult(callID: String, toolName: String, parts: [JSONValue], signature: String? = nil) -> AIToolResult {
    AIToolResult(
        toolCallID: callID, toolName: toolName, result: .null,
        modelOutput: ["type": "content", "value": .array(parts)],
        providerMetadata: signature.map { ["google": ["signature": .string($0)]] } ?? [:]
    )
}

struct GoogleInspectionFixture: Sendable {
    let name: String
    let mimeType: String
    let generateOptions: GoogleFilePartOptions
    let generateExpected: [String: JSONValue]
    let interactionsOptions: GoogleInteractionsFileOptions
    let interactionsExpected: [String: JSONValue]

    func interactionsWireFile(source: GoogleInspectionSource) -> JSONValue {
        var wire = interactionsExpected
        wire["mime_type"] = .string(mimeType)
        wire[source.isInline ? "data" : "uri"] = .string(source.isInline ? "AQID" : googleInspectionURI)
        return .object(wire)
    }
}

private let googleInspectionCases: [GoogleInspectionFixture] = [
    .init(
        name: "PDF pages", mimeType: "application/pdf",
        generateOptions: .init(mediaResolution: .high, documentMetadata: .init(startPage: 3, endPage: 4)),
        generateExpected: [
            "mediaResolution": ["level": "MEDIA_RESOLUTION_HIGH"],
            "documentMetadata": ["startPage": 3, "endPage": 4]
        ],
        interactionsOptions: .init(processing: .selection(.init(pageOptions: .init(startPage: 3, endPage: 4)))),
        interactionsExpected: ["type": "document", "processing": ["type": "static", "page_options": ["start_page": 3, "end_page": 4]]]
    ),
    .init(
        name: "Word text layers", mimeType: "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        generateOptions: .init(documentMetadata: .init(startPage: 2, endPage: 3, contentLayers: [.pageText])),
        generateExpected: ["documentMetadata": ["startPage": 2, "endPage": 3, "contentLayers": ["PAGE_TEXT"]]],
        interactionsOptions: .init(processing: .selection(.init(pageOptions: .init(startPage: 2, endPage: 3, contentLayers: [.pageText])))),
        interactionsExpected: [
            "type": "document",
            "processing": ["type": "static", "page_options": ["start_page": 2, "end_page": 3, "content_layers": ["page_text"]]]
        ]
    ),
    .init(
        name: "PowerPoint visual layers", mimeType: "application/vnd.openxmlformats-officedocument.presentationml.presentation",
        generateOptions: .init(documentMetadata: .init(startPage: 4, endPage: 5, contentLayers: [.pageImage])),
        generateExpected: ["documentMetadata": ["startPage": 4, "endPage": 5, "contentLayers": ["PAGE_IMAGE"]]],
        interactionsOptions: .init(resolution: .high, processing: .selection(.init(
            pageOptions: .init(startPage: 4, endPage: 5, contentLayers: [.pageImage])
        ))),
        interactionsExpected: [
            "type": "document", "resolution": "high",
            "processing": ["type": "static", "page_options": ["start_page": 4, "end_page": 5, "content_layers": ["page_image"]]]
        ]
    ),
    .init(
        name: "spreadsheet cells and formulas", mimeType: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        generateOptions: .init(spreadsheetMetadata: .init(sheetIndex: 3, visibleCells: "A1:C5", contentLayers: [.data, .formulas])),
        generateExpected: ["spreadsheetMetadata": ["sheetIndex": 3, "visibleCells": "A1:C5", "contentLayers": ["DATA", "FORMULAS"]]],
        interactionsOptions: .init(processing: .selection(.init(
            spreadsheetOptions: .init(sheetIndex: 3, visibleCells: "A1:C5", contentLayers: [.data, .formulas])
        ))),
        interactionsExpected: [
            "type": "document",
            "processing": ["type": "static", "spreadsheet_options": ["sheet_index": 3, "visible_cells": "A1:C5", "content_layers": ["data", "formulas"]]]
        ]
    ),
    .init(
        name: "OpenDocument sheet rendering", mimeType: "application/vnd.oasis.opendocument.spreadsheet",
        generateOptions: .init(spreadsheetMetadata: .init(sheetIndex: 1, visibleCells: "B5", contentLayers: [.visual])),
        generateExpected: ["spreadsheetMetadata": ["sheetIndex": 1, "visibleCells": "B5", "contentLayers": ["VISUAL"]]],
        interactionsOptions: .init(resolution: .medium, processing: .selection(.init(
            spreadsheetOptions: .init(sheetIndex: 1, visibleCells: "B5", contentLayers: [.visual])
        ))),
        interactionsExpected: [
            "type": "document", "resolution": "medium",
            "processing": ["type": "static", "spreadsheet_options": ["sheet_index": 1, "visible_cells": "B5", "content_layers": ["visual"]]]
        ]
    ),
    .init(
        name: "video frames", mimeType: "video/mp4",
        generateOptions: .init(videoMetadata: .init(startOffset: "10s", endOffset: "20s", fps: 2, contentLayers: [.frames])),
        generateExpected: ["videoMetadata": ["startOffset": "10s", "endOffset": "20s", "fps": 2, "contentLayers": ["FRAMES"]]],
        interactionsOptions: .init(processing: .selection(.init(startOffset: 10, endOffset: 20, fps: 2, contentLayers: [.frames]))),
        interactionsExpected: [
            "type": "video",
            "processing": ["type": "static", "start_offset": "10s", "end_offset": "20s", "fps": 2, "content_layers": ["frames"]]
        ]
    ),
    .init(
        name: "audio clip starting at zero", mimeType: "audio/mpeg",
        generateOptions: .init(audioMetadata: .init(startOffset: "0s", endOffset: "30.5s")),
        generateExpected: ["audioMetadata": ["startOffset": "0s", "endOffset": "30.5s"]],
        interactionsOptions: .init(processing: .selection(.init(startOffset: 0, endOffset: 30.5))),
        interactionsExpected: ["type": "audio", "processing": ["type": "static", "start_offset": "0s", "end_offset": "30.5s"]]
    )
]
