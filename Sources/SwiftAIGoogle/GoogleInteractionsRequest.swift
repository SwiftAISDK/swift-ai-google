import Foundation
import SwiftAIProvider
import SwiftAITransport
import SwiftAIProviderUtilities

@_spi(Vertex) public func googleInteractionsSupportedURLs() -> [String: [AISupportedURLPattern]] {
    let http = AISupportedURLPattern { url in
        ["https://", "http://"].contains { url.hasPrefix($0) && url.count > $0.count }
    }
    return [
        "*": [AISupportedURLPattern { $0.hasPrefix(googleFilesAPIURLPrefix) }],
        "image/*": [http],
        "application/pdf": [http],
        "audio/*": [http],
        "video/*": [
            AISupportedURLPattern { url in
                url.range(
                    of: #"^https?://(?:(?:www\.)?youtube\.com/watch\?v=|youtu\.be/).+"#,
                    options: .regularExpression
                ) != nil
            },
            AISupportedURLPattern { $0.hasPrefix("gs://") && $0.count > "gs://".count }
        ]
    ]
}

public func googleInteractionsHeaders(_ requestHeaders: [String: String]) -> [String: String] {
    requestHeaders
}

public struct GoogleInteractionsPreparedCall {
    public var body: [String: JSONValue]
    public var warnings: [AIWarning]
    public init(body: [String: JSONValue], warnings: [AIWarning]) {
        self.body = body
        self.warnings = warnings
    }

}

public func googleInteractionsPreparedCall(for request: LanguageModelRequest, modelID: String, agent: String?, stream: Bool) throws -> GoogleInteractionsPreparedCall {
    var options = googleGenerateContentOptions(from: request.extraBody)
    if let providerOptions = request.providerOptions["google"]?.objectValue {
        options.merge(providerOptions) { _, providerValue in providerValue }
    }
    let callResponseFormat = googleInteractionsResolvedCallResponseFormat(request: request, options: &options)
    let providerResponseFormat = options.removeValue(forKey: "responseFormat")
    try googleValidateImageOption(options["imageTask"], name: "imageTask", allowed: ["upscale", "svg_layering"])
    for entry in providerResponseFormat?.arrayValue ?? [] where entry["type"] == "image" {
        try googleValidateImageOption(entry["imageSize"], name: "responseFormat.imageSize", allowed: googleImageSizes)
        try googleValidateImageOption(entry["background"], name: "responseFormat.background", allowed: ["auto", "transparent", "opaque"])
    }
    let mediaResolution = try googleInteractionsMediaResolution(options["mediaResolution"])
    let optionSystemInstruction = try googleInteractionsSystemInstruction(options["systemInstruction"])
    let previousInteractionID = options["previousInteractionId"]?.stringValue
    let shouldPreserveFullHistory = options["store"]?.boolValue == false
    var conversionWarnings: [AIWarning] = []
    if previousInteractionID != nil, shouldPreserveFullHistory {
        conversionWarnings.append(AIWarning(
            type: "other",
            message: "google.interactions: providerOptions.google.previousInteractionId was set together with store: false. These are incoherent (the prior interaction cannot be referenced when nothing was stored on the server); the full history will be sent and previous_interaction_id will still be emitted."
        ))
    }
    let messages: [AIMessage]
    if let previousInteractionID, !shouldPreserveFullHistory {
        messages = googleInteractionsCompactMessages(
            request.messages,
            previousInteractionID: previousInteractionID
        )
    } else {
        messages = request.messages
    }
    let choice = request.toolChoice ?? options["toolChoice"]
    let choiceMode = choice?["type"]?.stringValue ?? choice?.stringValue
    let (systemTexts, input) = try googleInteractionsPrompt(
        messages,
        leadingSystemCount: request.messages.prefix { $0.role == .system }.count,
        tools: choiceMode == "none" ? [:] : request.tools,
        mediaResolution: mediaResolution,
        warnings: &conversionWarnings
    )
    if input.contains(where: { $0["type"] == "system_input" }),
       agent != nil || googleModelCapabilities(modelID)?.endpoints["interactions"]?.capabilities["systemInput"] != true {
        let subject = agent == nil ? "model \"\(modelID)\"" : "agent interactions"
        throw AIError.invalidArgument(argument: "prompt", message: "google.interactions system_input is unsupported for \(subject).")
    }
    let convertedSystemInstruction = systemTexts.isEmpty ? nil : systemTexts.joined(separator: "\n\n")
    let systemInstruction: String?
    if let convertedSystemInstruction, optionSystemInstruction != nil {
        conversionWarnings.append(AIWarning(
            type: "other",
            message: "google.interactions: both AI SDK system message and providerOptions.google.systemInstruction were set; using the AI SDK system message."
        ))
        systemInstruction = convertedSystemInstruction
    } else {
        systemInstruction = convertedSystemInstruction ?? optionSystemInstruction
    }

    var body: [String: JSONValue] = [
        agent == nil ? "model" : "agent": .string(agent ?? modelID),
        "input": .array(input)
    ]
    if let labels = options["labels"], labels != .null {
        guard let values = labels.objectValue, values.values.allSatisfy({ $0.stringValue != nil }) else { throw AIError.invalidArgument(argument: "labels", message: "Google Interactions labels must contain string values.") }
        body["labels"] = labels
    }
    let preparedTools = googleInteractionsPrepareNativeTools(request.tools, choice: choice)
    if !preparedTools.tools.isEmpty { body["tools"] = .array(preparedTools.tools) }
    if let choice = preparedTools.choice { body["tool_choice"] = choice }
    conversionWarnings += preparedTools.warnings
    if stream, agent == nil {
        body["stream"] = true
    }
    if let systemInstruction {
        body["system_instruction"] = .string(systemInstruction)
    }
    if agent == nil {
        var generationConfig: [String: JSONValue] = [:]
        if let temperature = request.temperature { generationConfig["temperature"] = .number(temperature) }
        if let topP = request.topP { generationConfig["top_p"] = .number(topP) }
        if let topK = request.topK { generationConfig["top_k"] = .number(Double(topK)) }
        if let seed = request.seed { generationConfig["seed"] = .number(Double(seed)) }
        if let maxOutputTokens = request.maxOutputTokens { generationConfig["max_output_tokens"] = .number(Double(maxOutputTokens)) }
        if !request.stopSequences.isEmpty { generationConfig["stop_sequences"] = .array(request.stopSequences) }
        if let thinkingLevel = mapReasoningToProviderEffort(
            reasoning: request.reasoning,
            effortMap: googleReasoningEffortMap(modelID),
            warnings: &conversionWarnings,
            providerOptionsEffort: options["thinkingLevel"]?.stringValue
        ) { generationConfig["thinking_level"] = .string(thinkingLevel) }
        if let thinkingSummaries = options["thinkingSummaries"] { generationConfig["thinking_summaries"] = thinkingSummaries }
        if let task = options["imageTask"], task != .null { generationConfig["image_config"] = ["task": task] }
        if !generationConfig.isEmpty {
            body["generation_config"] = .object(generationConfig)
        }
    }
    body.merge(googleInteractionsOptions(from: options, callResponseFormat: callResponseFormat, providerResponseFormat: providerResponseFormat, isAgent: agent != nil)) { _, new in new }
    return GoogleInteractionsPreparedCall(
        body: body,
        warnings: conversionWarnings + googleInteractionsWarnings(
            request: request,
            options: options,
            callResponseFormat: callResponseFormat,
            isAgent: agent != nil
        )
    )
}

private struct GoogleInteractionsSystemUpdate {
    var content: [JSONValue] = []
    var addedTools: [JSONValue] = []
    var removedTools: [JSONValue] = []

    var step: JSONValue {
        var step: [String: JSONValue] = ["type": "system_input", "content": .array(content)]
        if !addedTools.isEmpty { step["added_tools"] = .array(addedTools) }
        if !removedTools.isEmpty { step["removed_tools"] = .array(removedTools) }
        return .object(step)
    }
}

private func googleInteractionsPrompt(
    _ messages: [AIMessage],
    leadingSystemCount: Int,
    tools: [String: JSONValue],
    mediaResolution: String?,
    warnings: inout [AIWarning]
) throws -> (systemTexts: [String], steps: [JSONValue]) {
    var systemTexts: [String] = []
    var steps: [JSONValue] = []
    var replay = GoogleBuiltinToolReplay()
    var update: GoogleInteractionsSystemUpdate?
    let followingUserError = AIError.invalidArgument(
        argument: "prompt", message: "google.interactions system_input must be followed directly by a user message."
    )
    func activeTool(_ name: String) throws -> JSONValue {
        guard let tool = tools[name], !googleInteractionsIsProviderTool(tool) else {
            throw AIError.invalidArgument(
                argument: "prompt",
                message: "google.interactions system_input tool \"\(name)\": only registered, active function tools can be added or removed."
            )
        }
        return tool
    }
    func names(_ value: JSONValue?, field: String) throws -> [String] {
        guard let value else { return [] }
        guard let values = value.arrayValue else {
            throw AIError.invalidArgument(argument: field, message: "Expected an array of nonempty tool names.")
        }
        let names = values.compactMap(\.stringValue)
        guard names.count == values.count, names.allSatisfy({ !$0.isEmpty }) else {
            throw AIError.invalidArgument(argument: field, message: "Expected an array of nonempty tool names.")
        }
        return names
    }

    for (index, message) in messages.enumerated() {
        if message.role == .system {
            let options = message.providerMetadata["google"]
            let forceUpdate = options?["systemInput"]
            if let forceUpdate, forceUpdate != true {
                throw AIError.invalidArgument(argument: "systemInput", message: "Expected true.")
            }
            let added = try names(options?["addedTools"], field: "addedTools")
            let removed = try names(options?["removedTools"], field: "removedTools")
            let content = message.combinedText
            if index < leadingSystemCount, update == nil, forceUpdate == nil, added.isEmpty, removed.isEmpty {
                systemTexts.append(content)
                continue
            }
            var pending = update ?? GoogleInteractionsSystemUpdate()
            if !content.isEmpty { pending.content.append(.object(["type": "text", "text": .string(content)])) }
            for name in added {
                pending.addedTools.append(googleInteractionsFunctionDeclaration(name, tool: try activeTool(name)))
            }
            for name in removed {
                _ = try activeTool(name)
                pending.removedTools.append(.object(["type": "function", "name": .string(name)]))
            }
            update = pending
            continue
        }
        if update != nil, message.role != .user { throw followingUserError }
        let converted = try googleInteractionsSteps(message, replay: &replay, mediaResolution: mediaResolution, warnings: &warnings)
        if let pending = update {
            guard !converted.isEmpty,
                  !pending.content.isEmpty || !pending.addedTools.isEmpty || !pending.removedTools.isEmpty else {
                throw AIError.invalidArgument(
                    argument: "prompt",
                    message: "google.interactions system_input requires text or tool updates and a non-empty following user message."
                )
            }
            steps.append(pending.step)
            update = nil
        }
        steps.append(contentsOf: converted)
    }
    if update != nil { throw followingUserError }
    return (systemTexts, steps)
}

private func googleInteractionsMediaResolution(_ value: JSONValue?) throws -> String? {
    guard let value, value != .null else { return nil }
    guard let resolution = value.stringValue,
          ["low", "medium", "high", "ultra_high"].contains(resolution) else {
        throw AIError.invalidArgument(
            argument: "providerOptions.google.mediaResolution",
            message: "Google Interactions mediaResolution must be low, medium, high, or ultra_high."
        )
    }
    return resolution
}

private func googleInteractionsSystemInstruction(_ value: JSONValue?) throws -> String? {
    guard let value, value != .null else { return nil }
    guard let instruction = value.stringValue else {
        throw AIError.invalidArgument(
            argument: "providerOptions.google.systemInstruction",
            message: "Google Interactions systemInstruction must be a string."
        )
    }
    return instruction
}

private func googleInteractionsCompactMessages(
    _ messages: [AIMessage],
    previousInteractionID: String
) -> [AIMessage] {
    var output: [AIMessage] = []
    var droppedToolCallIDs = Set<String>()

    for message in messages {
        if message.role == .assistant {
            let matchesLinkedInteraction = message.content.contains { part in
                part.providerMetadata["google"]?["interactionId"]?.stringValue == previousInteractionID
            }
            if matchesLinkedInteraction {
                for part in message.content {
                    if case let .toolCall(call) = part {
                        droppedToolCallIDs.insert(call.id)
                    }
                }
                continue
            }
        } else if message.role == .tool {
            let remaining = message.content.filter { part in
                guard case let .toolResult(result) = part else { return true }
                return !droppedToolCallIDs.contains(result.toolCallID)
            }
            guard !remaining.isEmpty else { continue }
            var compacted = message
            compacted.content = remaining
            output.append(compacted)
            continue
        }
        output.append(message)
    }

    return output
}

private func googleInteractionsSteps(
    _ message: AIMessage,
    replay: inout GoogleBuiltinToolReplay,
    mediaResolution: String? = nil,
    warnings: inout [AIWarning]
) throws -> [JSONValue] {
    switch message.role {
    case .user:
        let content = try googleInteractionsContent(
            message.content,
            mediaResolution: mediaResolution,
            warnings: &warnings
        )
        return content.isEmpty ? [] : [.object(["type": .string("user_input"), "content": .array(content)])]
    case .assistant:
        var steps: [JSONValue] = []
        var pendingModelOutput: [JSONValue] = []
        func flushModelOutput() {
            guard !pendingModelOutput.isEmpty else { return }
            steps.append(.object(["type": .string("model_output"), "content": .array(pendingModelOutput)]))
            pendingModelOutput.removeAll(keepingCapacity: true)
        }

        for part in message.content {
            switch part {
            case let .reasoning(text, providerMetadata):
                flushModelOutput()
                var step: [String: JSONValue] = ["type": .string("thought")]
                if let signature = googleInteractionsSignature(from: providerMetadata) {
                    step["signature"] = .string(signature)
                }
                if !text.isEmpty {
                    step["summary"] = .array([.object([
                        "type": .string("text"),
                        "text": .string(text)
                    ])])
                }
                steps.append(.object(step))
            case let .toolCall(call):
                flushModelOutput()
                let arguments = googleInteractionsToolArguments(call.arguments)
                if call.providerExecuted {
                    if let step = replay.call(call, arguments: arguments, warnings: &warnings) { steps.append(step) }
                    continue
                }
                var step: [String: JSONValue] = [
                    "type": .string("function_call"),
                    "id": .string(call.id),
                    "name": .string(call.name),
                    "arguments": arguments
                ]
                if let signature = googleInteractionsSignature(from: call.providerMetadata), !signature.isEmpty {
                    step["signature"] = .string(signature)
                }
                steps.append(.object(step))
            case let .toolResult(result):
                flushModelOutput()
                if let step = replay.result(result, warnings: &warnings) { steps.append(step) }
            case let .custom(value, providerMetadata):
                flushModelOutput()
                let kind = value["kind"]?.stringValue
                let google = providerMetadata["google"]?.objectValue ?? [:]
                let signature = google["signature"]?.stringValue
                if kind == "google.processing_call",
                   let processingID = google["processingId"]?.stringValue {
                    var step: [String: JSONValue] = [
                        "type": .string("processing_call"),
                        "id": .string(processingID)
                    ]
                    if let signature { step["signature"] = .string(signature) }
                    steps.append(.object(step))
                } else if kind == "google.processing_result",
                          let processingCallID = google["processingCallId"]?.stringValue {
                    var step: [String: JSONValue] = [
                        "type": .string("processing_result"),
                        "call_id": .string(processingCallID)
                    ]
                    if let signature { step["signature"] = .string(signature) }
                    steps.append(.object(step))
                } else {
                    warnings.append(AIWarning(
                        type: "other",
                        message: "google.interactions: unsupported or invalid custom assistant content part \"\(kind ?? "unknown")\"; part dropped."
                    ))
                }
            default:
                pendingModelOutput.append(contentsOf: try googleInteractionsContent(
                    [part],
                    mediaResolution: mediaResolution,
                    warnings: &warnings
                ))
            }
        }
        flushModelOutput()
        return steps
    case .tool:
        return try message.content.compactMap { part -> JSONValue? in
            guard case let .toolResult(result) = part else {
                warnings.append(AIWarning(
                    type: "other",
                    message: "google.interactions: unsupported tool message content part; part dropped."
                ))
                return nil
            }
            return try googleInteractionsFunctionResult(result, mediaResolution: mediaResolution, warnings: &warnings)
        }
    case .system:
        return []
    }
}

private func googleInteractionsSignature(from providerMetadata: [String: JSONValue]) -> String? {
    providerMetadata["google"]?["signature"]?.stringValue
}

private func googleInteractionsToolArguments(_ arguments: String) -> JSONValue {
    guard let parsed = try? decodeJSONBody(Data(arguments.utf8)) else {
        return .object(["value": .string(arguments)])
    }
    if parsed.objectValue != nil {
        return parsed
    }
    return .object(["value": parsed])
}

private func googleInteractionsFunctionResult(
    _ result: AIToolResult,
    mediaResolution: String?,
    warnings: inout [AIWarning]
) throws -> JSONValue {
    let converted = try googleInteractionsFunctionResultValue(
        result,
        mediaResolution: mediaResolution,
        warnings: &warnings
    )
    var block: [String: JSONValue] = [
        "type": .string("function_result"),
        "call_id": .string(result.toolCallID),
        "name": .string(result.toolName),
        "result": converted.value
    ]
    if result.isError || converted.isError {
        block["is_error"] = .bool(true)
    }
    if let signature = googleInteractionsSignature(from: result.providerMetadata) {
        block["signature"] = .string(signature)
    }
    return .object(block)
}

private func googleInteractionsFunctionResultValue(
    _ result: AIToolResult,
    mediaResolution: String?,
    warnings: inout [AIWarning]
) throws -> (value: JSONValue, isError: Bool) {
    let output = result.modelOutput ?? result.result
    if let text = output.stringValue {
        return (.string(text), false)
    }
    guard let object = output.objectValue,
          let type = object["type"]?.stringValue else {
        return (.string(googleJSONString(output) ?? ""), false)
    }
    switch type {
    case "text", "error-text":
        return (.string(object["value"]?.stringValue ?? ""), type == "error-text")
    case "json", "error-json":
        return (.string(googleJSONString(object["value"] ?? .object([:])) ?? ""), type == "error-json")
    case "execution-denied":
        return (.string(object["reason"]?.stringValue ?? "Tool execution denied by user."), true)
    case "content":
        let blocks = try (object["value"]?.arrayValue ?? []).compactMap { item in
            try googleInteractionsFunctionResultContent(item, mediaResolution: mediaResolution, warnings: &warnings)
        }
        return (.array(blocks), false)
    default:
        return (.string(googleJSONString(object["value"] ?? output) ?? ""), false)
    }
}

private func googleInteractionsFunctionResultContent(
    _ item: JSONValue,
    mediaResolution: String?,
    warnings: inout [AIWarning]
) throws -> JSONValue? {
    switch item["type"]?.stringValue {
    case "text":
        return .object([
            "type": .string("text"),
            "text": .string(item["text"]?.stringValue ?? "")
        ])
    case "file":
        guard let file = GooglePromptFile(toolContent: item) else {
            warnings.append(AIWarning(
                type: "other",
                message: "google.interactions: malformed tool-result file part; part dropped."
            ))
            return nil
        }
        if case .text = file.source, file.mediaType.split(separator: "/").first == "image" {
            warnings.append(AIWarning(
                type: "other",
                message: "google.interactions: tool-result image part with `data.type === \"text\"` is not representable as an image; part dropped."
            ))
            return nil
        }
        return try googleInteractionsFileContent(file, mediaResolution: mediaResolution, warnings: &warnings)
    default:
        warnings.append(AIWarning(
            type: "other",
            message: "google.interactions: unsupported tool-result content part; part dropped."
        ))
        return nil
    }
}

func googleInteractionsContent(
    _ content: [AIContentPart],
    mediaResolution: String? = nil,
    warnings: inout [AIWarning]
) throws -> [JSONValue] {
    try content.compactMap { part in
        switch part {
        case let .text(text, _):
            return .object(["type": .string("text"), "text": .string(text)])
        case let .reasoning(text, _):
            return .object(["type": .string("text"), "text": .string(text)])
        case let .imageURL(url, providerMetadata):
            let file = GooglePromptFile(mediaType: "image", source: .url(url), providerMetadata: providerMetadata)
            return try googleInteractionsFileContent(file, mediaResolution: mediaResolution, warnings: &warnings)
        case let .data(mimeType, data, providerMetadata),
             let .file(mimeType, data, _, providerMetadata):
            let resolvedMimeType = try resolveFullMediaType(mediaType: mimeType, data: data)
            let file = GooglePromptFile(
                mediaType: resolvedMimeType,
                source: .base64(data.base64EncodedString()),
                providerMetadata: providerMetadata
            )
            return try googleInteractionsFileContent(file, mediaResolution: mediaResolution, warnings: &warnings)
        case let .providerReference(mimeType, reference, _, providerMetadata):
            let file = GooglePromptFile(mediaType: mimeType, source: .reference(reference), providerMetadata: providerMetadata)
            return try googleInteractionsFileContent(file, mediaResolution: mediaResolution, warnings: &warnings)
        case let .toolCall(call):
            return .object([
                "type": .string("function_call"),
                "name": .string(call.name),
                "arguments": googleToolArguments(call.arguments)
            ])
        case let .toolResult(result):
            return .object([
                "type": .string("function_response"),
                "name": .string(result.toolName),
                "response": result.modelOutput ?? result.result
            ])
        case .reasoningFile, .custom, .toolApprovalRequest, .toolApprovalResponse:
            return .object(["type": .string("text"), "text": .string("")])
        }
    }
}

private func googleInteractionsFileContent(
    _ file: GooglePromptFile,
    mediaResolution: String?,
    warnings: inout [AIWarning]
) throws -> JSONValue? {
    if case let .text(text) = file.source {
        return .object(["type": "text", "text": .string(text)])
    }
    let topLevel = file.mediaType.split(separator: "/", maxSplits: 1).first ?? ""
    let kind: String
    switch topLevel {
    case "image", "audio", "video":
        kind = String(topLevel)
    case "application", "text":
        kind = "document"
    default:
        warnings.append(AIWarning(
            type: "other",
            message: "google.interactions: unsupported file media type \"\(file.mediaType)\"; part dropped."
        ))
        return nil
    }
    var block = try googleInteractionsFileFields(file.providerMetadata, kind: kind, mediaResolution: mediaResolution)
    if let reference = file.providerMetadata["google"]?["referenceType"], reference != .null {
        try googleValidateImageOption(reference, name: "referenceType", allowed: ["base_image", "mask"])
        if kind == "image" {
            block["annotations"] = [["type": "image_metadata", "reference_type": reference]]
        } else {
            warnings.append(.init(type: "other", message: "google.interactions: referenceType applies to image parts only; ignored for \"\(file.mediaType)\"."))
        }
    }
    block["type"] = .string(kind)
    if isFullMediaType(file.mediaType) { block["mime_type"] = .string(file.mediaType) }
    switch file.source {
    case let .base64(data):
        block["data"] = .string(data)
        block["mime_type"] = .string(file.resolvedMediaType(base64: data))
    case let .url(url):
        block["uri"] = .string(url)
    case let .reference(reference):
        block["uri"] = .string(try resolveProviderReference(reference, provider: "google"))
    case .text, .other:
        warnings.append(AIWarning(type: "other", message: "google.interactions: malformed file data; part dropped."))
        return nil
    }
    return .object(block)
}

func googleInteractionsOptions(from extraBody: [String: JSONValue], callResponseFormat: JSONValue?, providerResponseFormat: JSONValue?, isAgent: Bool) -> [String: JSONValue] {
    var output: [String: JSONValue] = [:]
    if let previousInteractionId = extraBody["previousInteractionId"] { output["previous_interaction_id"] = previousInteractionId }
    if let serviceTier = extraBody["serviceTier"] { output["service_tier"] = serviceTier }
    if let store = extraBody["store"] { output["store"] = store }
    if let background = extraBody["background"] { output["background"] = background }
    if let responseModalities = extraBody["responseModalities"] { output["response_modalities"] = responseModalities }
    let responseFormat = googleInteractionsResponseFormat(callResponseFormat: callResponseFormat, providerResponseFormat: providerResponseFormat, isAgent: isAgent)
    if !responseFormat.isEmpty {
        output["response_format"] = .array(responseFormat)
    }
    if isAgent, let agentConfig = extraBody["agentConfig"] { output["agent_config"] = googleInteractionsSnakeCaseObject(agentConfig) }
    if isAgent, let environment = extraBody["environment"] { output["environment"] = googleInteractionsSnakeCaseObject(environment) }
    return output
}

func googleInteractionsResolvedCallResponseFormat(request: LanguageModelRequest, options: inout [String: JSONValue]) -> JSONValue? {
    if let responseFormat = request.responseFormat {
        if googleInteractionsIsCallResponseFormat(options["responseFormat"]) {
            options.removeValue(forKey: "responseFormat")
        }
        return googleInteractionsResponseFormatJSON(responseFormat)
    }
    guard googleInteractionsIsCallResponseFormat(options["responseFormat"]) else {
        return nil
    }
    return options.removeValue(forKey: "responseFormat")
}

func googleInteractionsIsCallResponseFormat(_ value: JSONValue?) -> Bool {
    guard let type = value?.objectValue?["type"]?.stringValue else { return false }
    return type == "json" || type == "text"
}

func googleInteractionsResponseFormatJSON(_ responseFormat: AIResponseFormat) -> JSONValue? {
    switch responseFormat {
    case .text:
        return nil
    case let .json(schema, name, description):
        return .object([
            "type": .string("json"),
            "schema": schema,
            "name": name.map(JSONValue.string),
            "description": description.map(JSONValue.string)
        ])
    }
}

func googleInteractionsResponseFormat(callResponseFormat: JSONValue?, providerResponseFormat: JSONValue?, isAgent: Bool) -> [JSONValue] {
    var entries: [JSONValue] = []
    if !isAgent, callResponseFormat?["type"]?.stringValue == "json" {
        var entry: [String: JSONValue] = [
            "type": .string("text"),
            "mime_type": .string("application/json")
        ]
        if let schema = callResponseFormat?["schema"] {
            entry["schema"] = schema
        }
        entries.append(.object(entry))
    }
    if let providerResponseFormat {
        if let providerEntries = providerResponseFormat.arrayValue {
            entries.append(contentsOf: providerEntries.map(googleInteractionsSnakeCaseObject))
        } else {
            entries.append(googleInteractionsSnakeCaseObject(providerResponseFormat))
        }
    }
    return entries
}

func googleInteractionsWarnings(request: LanguageModelRequest, options: [String: JSONValue], callResponseFormat: JSONValue?, isAgent: Bool) -> [AIWarning] {
    var warnings: [AIWarning] = []
    if !isAgent {
        if request.frequencyPenalty != nil {
            warnings.append(AIWarning(type: "unsupported", feature: "frequencyPenalty"))
        }
        if request.presencePenalty != nil {
            warnings.append(AIWarning(type: "unsupported", feature: "presencePenalty"))
        }
        return warnings
    }

    if callResponseFormat?["type"]?.stringValue == "json" {
        warnings.append(AIWarning(
            type: "other",
            message: "google.interactions: structured output (responseFormat) is not supported when an agent is set; responseFormat will be ignored."
        ))
    }

    var droppedFields: [String] = []
    if request.temperature != nil { droppedFields.append("temperature") }
    if request.topP != nil { droppedFields.append("topP") }
    if request.topK != nil { droppedFields.append("topK") }
    if request.frequencyPenalty != nil { droppedFields.append("frequencyPenalty") }
    if request.presencePenalty != nil { droppedFields.append("presencePenalty") }
    if request.seed != nil { droppedFields.append("seed") }
    if !request.stopSequences.isEmpty { droppedFields.append("stopSequences") }
    if request.maxOutputTokens != nil { droppedFields.append("maxOutputTokens") }
    if isCustomReasoning(request.reasoning) { droppedFields.append("reasoning") }
    if options["thinkingLevel"] != nil { droppedFields.append("thinkingLevel") }
    if options["thinkingSummaries"] != nil { droppedFields.append("thinkingSummaries") }
    if let task = options["imageTask"], task != .null { droppedFields.append("imageTask") }
    if options["imageConfig"] != nil { droppedFields.append("imageConfig") }
    if !droppedFields.isEmpty {
        let verb = droppedFields.count == 1 ? "is" : "are"
        warnings.append(AIWarning(
            type: "other",
            message: "google.interactions: \(droppedFields.joined(separator: ", ")) \(verb) not supported when an agent is set; use providerOptions.google.agentConfig instead. Dropped from the request body."
        ))
    }
    return warnings
}

func googleInteractionsSnakeCaseObject(_ value: JSONValue) -> JSONValue {
    guard let object = value.objectValue else { return value }
    var converted: [String: JSONValue] = [:]
    for (key, value) in object {
        if value == .null, ["background", "imageSize"].contains(key), object["type"] == "image" { continue }
        let mappedKey: String
        switch key {
        case "mimeType": mappedKey = "mime_type"
        case "aspectRatio": mappedKey = "aspect_ratio"
        case "imageSize": mappedKey = "image_size"
        case "gcsUri": mappedKey = "gcs_uri"
        case "startOffset": mappedKey = "start_offset"
        case "endOffset": mappedKey = "end_offset"
        case "thinkingSummaries": mappedKey = "thinking_summaries"
        case "collaborativePlanning": mappedKey = "collaborative_planning"
        default: mappedKey = key
        }
        converted[mappedKey] = googleInteractionsSnakeCaseObject(value)
    }
    return .object(converted)
}
