import Foundation
import SwiftAIProvider
import SwiftAITransport
import SwiftAIProviderUtilities

public enum GoogleRealtimeAPI: String, Sendable {
    case live
    case interactions
}

/// The Interactions API requires one serializer per connection. Each parser
/// tracks its own turns and shares function names with that serializer.
public final class GoogleInteractionsRealtimeModel: AIRealtimeModelV4, AIRealtimeModelV4ValidationHooks, Sendable {
    public let providerID: String
    public let modelID: String
    public let capabilities: AIRealtimeModelCapabilities?
    private let config: GoogleModelConfiguration
    private let conversation: AIRealtimeConversationMode
    private let names: InteractionCallNames
    private let parser: InteractionParser
    private let serializer: InteractionSerializer

    init(modelID: String, config: GoogleModelConfiguration, conversation: AIRealtimeConversationMode) {
        self.modelID = modelID
        self.config = config
        self.conversation = conversation
        let base = config.providerID.hasSuffix(".generative-ai") ? String(config.providerID.dropLast(".generative-ai".count)) : config.providerID
        providerID = base + ".realtime"
        capabilities = .init(conversation: conversation, transports: [.webSocket], connections: [.serverWebSocket],
                             startup: .sessionUpdate, finalization: .sessionClose)
        let names = InteractionCallNames()
        self.names = names
        parser = InteractionParser(conversation: conversation, names: names)
        serializer = InteractionSerializer(modelID: modelID, conversation: conversation, names: names)
    }

    public func getServerWebSocketConfig() throws -> AIRealtimeWebSocketConfiguration {
        guard var url = URLComponents(string: config.baseURL) else { throw AIError.invalidURL(config.baseURL) }
        url.scheme = url.scheme == "http" ? "ws" : "wss"
        url.path = withoutTrailingSlash(url.path) + "/interactions/live"
        guard let endpoint = url.url else { throw AIError.invalidURL(config.baseURL) }
        return .init(url: endpoint.absoluteString, headers: config.headers)
    }

    public func getResolvedServerWebSocketConfig() async throws -> AIRealtimeWebSocketConfiguration {
        var socket = try getServerWebSocketConfig()
        socket.headers = try await config.http.resolvedHeaders()
        return socket
    }

    public func getValidatedWebSocketConfig(token: String, url: String) throws -> AIRealtimeWebSocketConfiguration {
        throw unsupported("client secrets; connect from a server")
    }

    /// The legacy nonthrowing hook has no client endpoint for this server-only model.
    public func getWebSocketConfig(token: String, url: String) -> AIRealtimeWebSocketConfiguration {
        .init(url: "")
    }

    public func parseServerEvent(_ raw: JSONValue) -> [AIRealtimeServerEvent] { parser.parse(raw) }

    public func createServerEventParser() -> AIRealtimeServerEventParser {
        let parser = InteractionParser(conversation: conversation, names: names)
        return { parser.parse($0) }
    }

    public func serializeClientEvent(_ event: AIRealtimeClientEvent) async throws -> AIRealtimeWireMessage? {
        try await serializer.serialize(event)
    }

    public func buildSessionConfig(_ config: AIRealtimeSessionConfiguration) -> JSONValue {
        (try? buildValidatedSessionConfig(config)) ?? .null
    }

    public func buildSessionConfig(_ config: AIRealtimeSessionConfiguration, intent: AIRealtimeSessionIntent) throws -> JSONValue {
        guard intent == .conversation else { throw unsupported("transcription intent") }
        return try buildValidatedSessionConfig(config)
    }

    public func buildValidatedSessionConfig(_ config: AIRealtimeSessionConfiguration) throws -> JSONValue {
        try interactionCreate(config, modelID: modelID, conversation: conversation)
    }
}

private func unsupported(_ detail: String) -> AIError {
    .invalidArgument(argument: "realtime", message: "Gemini Live Interactions API \(detail)")
}

private func interactionTools(_ config: AIRealtimeSessionConfiguration, includeSearch: Bool) -> [JSONValue] {
    var tools = (config.tools ?? []).map { tool in
        JSONValue.object(["type": "function", "name": .string(tool.name), "description": tool.description.map(JSONValue.string),
                          "parameters": tool.parameters])
    }
    if includeSearch && config.providerOptions?["google"]?["googleSearch"] == true { tools.append(["type": "google_search"]) }
    return tools
}

private func interactionCreate(_ config: AIRealtimeSessionConfiguration, modelID: String,
                               conversation: AIRealtimeConversationMode) throws -> JSONValue {
    let google = config.providerOptions?["google"]
    var generation: [String: JSONValue] = [:]
    if config.voice != nil || google?["language"]?.stringValue != nil {
        generation["speech_config"] = .array([.object(["voice": config.voice.map(JSONValue.string), "language": google?["language"]])])
    }
    if let level = google?["thinkingConfig"]?["thinkingLevel"]?.stringValue {
        guard ["minimal", "low", "medium", "high"].contains(level) else {
            throw AIError.invalidArgument(argument: "providerOptions.google.thinkingConfig.thinkingLevel",
                                          message: "Unsupported thinking level '\(level)' of Gemini Live Interactions. Use minimal, low, medium, or high.")
        }
        generation["thinking_level"] = .string(level)
    }
    var audio: [String: JSONValue] = [:]
    if let detection = config.turnDetection {
        if detection.type == .disabled {
            guard conversation == .turnBased else { throw unsupported("manual turn detection in continuous conversations; turn-taking is automatic") }
            audio["vad_mode"] = "manual"
        } else if detection.silenceDurationMilliseconds != nil || detection.prefixPaddingMilliseconds != nil {
            guard conversation == .turnBased else { throw unsupported("turn detection tuning in continuous conversations; turn-taking is automatic") }
            audio["silence_duration_ms"] = detection.silenceDurationMilliseconds.map { .number(Double($0)) }
            audio["prefix_padding_ms"] = detection.prefixPaddingMilliseconds.map { .number(Double($0)) }
        }
    }
    if let input = config.inputAudioFormat {
        guard input.type == "audio/pcm" else { throw unsupported("input audio format \(input.type); use audio/pcm") }
        if let rate = input.rate { audio["input_stream"] = .string("audio/pcm;rate=\(rate)") }
    }
    if let output = config.outputAudioFormat, output.type != "audio/pcm" || (output.rate != nil && output.rate != 24000) {
        throw unsupported("output audio format \(output.type) at \(output.rate.map(String.init) ?? "an unspecified") Hz; output is audio/pcm at 24000 Hz")
    }
    if !audio.isEmpty { generation["audio_config"] = .object(audio) }
    let tools = interactionTools(config, includeSearch: true)
    return .object([
        "event_type": "interaction.create", "model": .string(modelID), "store": false,
        "system_instruction": config.instructions.map(JSONValue.string),
        "tools": tools.isEmpty ? nil : .array(tools), "generation_config": generation.isEmpty ? nil : .object(generation)
    ])
}

private final class InteractionCallNames: @unchecked Sendable {
    private let lock = NSLock()
    private var names: [String: String] = [:]
    subscript(id: String) -> String? {
        get { lock.withLock { names[id] } }
        set { lock.withLock { names[id] = newValue } }
    }
}

private actor InteractionSerializer {
    let modelID: String
    let conversation: AIRealtimeConversationMode
    let names: InteractionCallNames
    var current: AIRealtimeSessionConfiguration?

    init(modelID: String, conversation: AIRealtimeConversationMode, names: InteractionCallNames) {
        self.modelID = modelID
        self.conversation = conversation
        self.names = names
    }

    func serialize(_ event: AIRealtimeClientEvent) throws -> AIRealtimeWireMessage? {
        switch event {
        case let .sessionUpdate(config), let .sessionUpdateWithEventID(config, _):
            return try update(config).map(AIRealtimeWireMessage.json)
        case let .inputAudioAppend(audio), let .inputAudioAppendWithEventID(audio, _):
            return .json(["event_type": "input.audio.append", "data": .string(audio)])
        case let .inputVideoAppend(frame, mediaType, _):
            return .json(["event_type": "input.video.append", "data": .string(frame), "mime_type": .string(mediaType)])
        case .inputAudioClear:
            return current?.turnDetection?.type == .disabled ? .json(["event_type": "input.audio.activity_start"]) : nil
        case .inputAudioCommit:
            return current?.turnDetection?.type == .disabled ? .json(["event_type": "input.audio.activity_end"]) : nil
        case .responseCreate, .responseCancel, .conversationItemTruncate: return nil
        case .sessionClose: return .json(["event_type": "interaction.complete"])
        case let .conversationItemCreate(item):
            switch item {
            case let .textMessage(text):
                guard conversation == .turnBased else { throw unsupported("text input in continuous conversations; stream audio instead") }
                return .json(["event_type": "input", "content": [["type": "text", "text": .string(text)]]])
            case .audioMessage: throw unsupported("audio message items; stream audio instead")
            case let .functionCallOutput(callID, name, output):
                let value = (try? secureJSONParse(output)) ?? .string(output)
                return .json(.object(["event_type": "function_result", "call_id": .string(callID),
                    "name": (name ?? names[callID]).map(JSONValue.string), "is_error": false,
                    "result": value.objectValue == nil ? ["output": value] : value]))
            }
        case .sessionStart: throw unsupported("client event: session-start")
        case .inputAudioMute: throw unsupported("client event: input-audio-mute")
        case .inputAudioUnmute: throw unsupported("client event: input-audio-unmute")
        case .contextAppend: throw unsupported("client event: context-append")
        }
    }

    private func update(_ config: AIRealtimeSessionConfiguration) throws -> JSONValue? {
        guard var merged = current else {
            let create = try interactionCreate(config, modelID: modelID, conversation: conversation)
            current = config
            return create
        }
        let continuous = conversation == .continuous
        let supported = continuous ? "only custom function tools can be updated" : "only instructions and tools can be updated"
        func check<T: Equatable>(_ key: String, _ value: T?, _ old: T?) throws {
            if let value, value != old { throw unsupported("mid-session change of \(key); \(supported)") }
        }
        try check("voice", config.voice, merged.voice)
        try check("inputAudioFormat", config.inputAudioFormat, merged.inputAudioFormat)
        try check("outputAudioFormat", config.outputAudioFormat, merged.outputAudioFormat)
        try check("inputAudioTranscription", config.inputAudioTranscription, merged.inputAudioTranscription)
        try check("outputAudioTranscription", config.outputAudioTranscription, merged.outputAudioTranscription)
        try check("outputModalities", config.outputModalities, merged.outputModalities)
        try check("turnDetection", config.turnDetection, merged.turnDetection)
        if continuous { try check("instructions", config.instructions, merged.instructions) }
        var google = merged.providerOptions?["google"]?.objectValue ?? [:]
        let next = config.providerOptions?["google"]?.objectValue ?? [:]
        for (key, value) in next where continuous || key != "googleSearch" {
            try check("providerOptions.google.\(key)", value, google[key])
        }
        let searchChanged = next["googleSearch"] != nil && next["googleSearch"] != google["googleSearch"]
        if searchChanged {
            google["googleSearch"] = next["googleSearch"]
            var options = merged.providerOptions ?? [:]
            options["google"] = .object(google)
            merged.providerOptions = options
        }
        if let tools = config.tools { merged.tools = tools }
        if let instructions = config.instructions { merged.instructions = instructions }
        current = merged
        var update: [String: JSONValue] = ["event_type": "interaction.update"]
        if !continuous { update["system_instruction"] = config.instructions.map(JSONValue.string) }
        if config.tools != nil || searchChanged { update["tools"] = .array(interactionTools(merged, includeSearch: !continuous)) }
        return update.count == 1 ? nil : .object(update)
    }
}

private final class InteractionParser: @unchecked Sendable {
    private struct Transcript {
        let user: Bool
        let responseID: String
        let itemID: String
        var text = ""
    }

    private let lock = NSLock()
    private let turnBased: Bool
    private let names: InteractionCallNames
    private var counter = 0
    private var open = false
    private var audio = false
    private var transcripts: [String: Transcript] = [:]
    private var usage: [String: JSONValue] = [:]
    private var responseID: String { "google-resp-\(counter)" }
    private var itemID: String { "google-item-\(counter)" }

    init(conversation: AIRealtimeConversationMode, names: InteractionCallNames) {
        turnBased = conversation == .turnBased
        self.names = names
    }

    func parse(_ raw: JSONValue) -> [AIRealtimeServerEvent] {
        lock.withLock { (raw["events"]?.arrayValue ?? [raw]).flatMap(parseEvent) }
    }

    private func start(_ raw: JSONValue) -> [AIRealtimeServerEvent] {
        guard !open else { return [] }
        counter += 1
        open = true
        audio = false
        usage = [:]
        return [.responseCreated(responseID: responseID, raw: raw)]
    }

    private func close(_ status: String, raw: JSONValue) -> [AIRealtimeServerEvent] {
        guard open else { return [] }
        var events: [AIRealtimeServerEvent] = []
        if audio { events.append(.audioDone(responseID: responseID, itemID: itemID, raw: raw)) }
        events.append(.responseDone(responseID: responseID, status: status, raw: includingUsage(raw, usage)))
        open = false
        audio = false
        usage = [:]
        return events
    }

    private func parseEvent(_ raw: JSONValue) -> [AIRealtimeServerEvent] {
        let type = raw["event_type"]?.stringValue ?? "unknown"
        let id = raw["interaction_id"]?.stringValue ?? raw["interaction"]?["id"]?.stringValue
        let custom = [AIRealtimeServerEvent.custom(rawType: type, raw: raw)]
        switch type {
        case "interaction.created", "interaction.connected":
            var events: [AIRealtimeServerEvent] = [.sessionCreated(sessionID: id, raw: raw)]
            if let id { events.append(.sessionStarted(sessionID: id, delegationMode: nil, raw: raw)) }
            return events
        case "interaction.status_update":
            let status = raw["status"]?.stringValue ?? "unknown"
            var events: [AIRealtimeServerEvent] = []
            if status == "in_progress" { events = start(raw) }
            else if !["queued", "requires_continuation"].contains(status) { events = close(status == "idle" ? "completed" : status, raw: raw) }
            if let seconds = sessionSeconds(raw) { events.append(.sessionUsage(usage: .init(seconds: seconds), contextWindowUsageRatio: nil, raw: raw)) }
            return events.isEmpty ? custom : events
        case "interaction.completed", "interaction.cancelled", "interaction.canceled":
            if raw["interaction"]?["status"] == "requires_continuation" { return custom }
            let reason = type == "interaction.completed" ? "completed" : "cancelled"
            return close(reason, raw: raw) + [.sessionClosed(sessionID: id, usage: .init(seconds: sessionSeconds(raw) ?? 0), reason: reason, raw: raw)]
        case "usage_update":
            let delta = interactionUsage(raw["usage"] ?? raw)
            if !open { return [.custom(rawType: type, raw: includingUsage(raw, delta))] }
            for (key, value) in delta { usage[key] = .number((usage[key]?.doubleValue ?? 0) + (value.doubleValue ?? 0)) }
            return custom
        case "output.audio.start": return turnBased && !open ? start(raw) : custom
        case "output.audio.append":
            guard let data = raw["data"]?.stringValue, !data.isEmpty else { return custom }
            if !turnBased { return [.audioChunk(delta: data, raw: raw)] }
            let events = start(raw)
            audio = true
            return events + [.audioDelta(responseID: responseID, itemID: itemID, delta: data, raw: raw)]
        case "output.audio.stop":
            guard turnBased && audio else { return custom }
            audio = false
            return [.audioDone(responseID: responseID, itemID: itemID, raw: raw)]
        case "output.transcript.start", "output.transcript.delta", "output.transcript.stop":
            return transcriptEvents(raw, type: type, custom: custom)
        case "function_call":
            guard let callID = raw["call_id"]?.stringValue, let name = raw["name"]?.stringValue else { return custom }
            names[callID] = name
            let args = raw["arguments"] ?? [:]
            let arguments = args.stringValue ?? String(decoding: (try? encodeJSONBody(args)) ?? Data("{}".utf8), as: UTF8.self)
            return (turnBased ? start(raw) : []) + [
                .functionCallArgumentsDelta(responseID: responseID, itemID: itemID, callID: callID, delta: arguments, raw: raw),
                .functionCallArgumentsDone(responseID: responseID, itemID: itemID, callID: callID, name: name, arguments: arguments, raw: raw)
            ]
        case "output.interrupted": return [.speechStarted(itemID: nil, raw: raw)]
        case "error":
            let code = raw["error"]?["code"] ?? raw["code"] ?? raw["error"]?["status"]
            let message = raw["error"]?["message"]?.stringValue ?? raw["message"]?.stringValue ?? "Gemini Live Interactions error"
            return [.error(message: message, code: code?.stringValue ?? code?.intValue.map(String.init), raw: raw)]
        default: return custom
        }
    }

    private func transcriptEvents(_ raw: JSONValue, type: String, custom: [AIRealtimeServerEvent]) -> [AIRealtimeServerEvent] {
        guard let id = raw["transcript_id"]?.stringValue else { return custom }
        if type == "output.transcript.stop" {
            guard let transcript = transcripts.removeValue(forKey: id) else { return custom }
            if transcript.user {
                return transcript.text.isEmpty ? custom : [.inputTranscriptionCompleted(itemID: transcript.itemID, transcript: transcript.text, raw: raw)]
            }
            return [.audioTranscriptDone(responseID: transcript.responseID, itemID: transcript.itemID, transcript: transcript.text, raw: raw)]
        }
        let text = raw["text"]?.stringValue ?? ""
        let starting = type == "output.transcript.start"
        if !starting && (text.isEmpty || raw["transcription_type"]?.stringValue?.lowercased() == "interim") { return custom }
        var events: [AIRealtimeServerEvent] = []
        if starting || transcripts[id] == nil {
            let user = raw["source"] == "user"
            if turnBased && !user { events = start(raw) }
            let item = user ? "google-input-\(id)" : (turnBased ? itemID : "google-transcript-\(id)")
            transcripts[id] = Transcript(user: user, responseID: responseID, itemID: item)
        }
        if starting { return events.isEmpty ? custom : events }
        guard var transcript = transcripts[id] else { return custom }
        transcript.text += text
        transcripts[id] = transcript
        if transcript.user {
            events.append(.inputTranscriptionCompleted(itemID: transcript.itemID, transcript: transcript.text, raw: raw))
        } else {
            events.append(.audioTranscriptDelta(responseID: transcript.responseID, itemID: transcript.itemID, delta: text, raw: raw))
        }
        return events
    }

    private func sessionSeconds(_ raw: JSONValue) -> Double? {
        for source in [raw["usage"], raw["interaction"]?["usage"], raw] {
            let audio = source?["total_audio_seconds"]?.doubleValue
            let video = source?["total_audio_video_seconds"]?.doubleValue
            if audio != nil || video != nil { return (audio ?? 0) + (video ?? 0) }
        }
        return nil
    }

    private func includingUsage(_ raw: JSONValue, _ usage: [String: JSONValue]) -> JSONValue {
        guard !usage.isEmpty, var fields = raw.objectValue else { return raw }
        // The shared Swift event API exposes normalized usage through raw.usage.
        if let original = fields["usage"] { fields["googleUsage"] = original }
        fields["usage"] = .object(usage)
        return .object(fields)
    }

    private func interactionUsage(_ source: JSONValue) -> [String: JSONValue] {
        var result: [String: JSONValue] = [:]
        if let input = source["total_input_tokens"]?.doubleValue {
            result["inputTokens"] = .number(input + (source["total_tool_use_tokens"]?.doubleValue ?? 0))
        }
        if let output = source["total_output_tokens"]?.doubleValue {
            result["outputTokens"] = .number(output + (source["total_thought_tokens"]?.doubleValue ?? 0))
        }
        result["cachedInputTokens"] = source["total_cached_tokens"]
        for (key, prefix) in [("input", "input"), ("output", "output"), ("cached", "cachedInput")] {
            for detail in source["\(key)_tokens_by_modality"]?.arrayValue ?? [] {
                guard let modality = detail["modality"]?.stringValue?.lowercased(), ["audio", "text"].contains(modality),
                      let count = detail["tokens"]?.doubleValue else { continue }
                let field = prefix + modality.capitalized + "Tokens"
                result[field] = .number((result[field]?.doubleValue ?? 0) + count)
            }
        }
        return result
    }
}
