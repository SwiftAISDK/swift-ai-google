import Foundation
import Testing
import SwiftAIProvider
@testable import SwiftAIGoogle

private func interactions(_ conversation: AIRealtimeConversationMode = .turnBased, baseURL: String? = nil) throws -> any AIRealtimeModelV4 {
    let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "test-key", baseURL: baseURL))
    return try provider.realtimeModel("test-model", api: .interactions, conversation: conversation)
}

@Test func interactionsRealtimeConnectionAndCapabilities() async throws {
    let model = try interactions()
    #expect(model.providerID == "google.realtime")
    #expect(model.capabilities == .init(conversation: .turnBased, transports: [.webSocket], connections: [.serverWebSocket], startup: .sessionUpdate, finalization: .sessionClose))
    let socket = try await model.getResolvedServerWebSocketConfig()
    #expect(socket.url == "wss://generativelanguage.googleapis.com/v1beta/interactions/live")
    #expect(socket.headers["x-goog-api-key"] == "test-key")
    let custom = try interactions(.continuous, baseURL: "http://localhost:8080/proxy/v1beta/")
    #expect(try custom.getServerWebSocketConfig().url == "ws://localhost:8080/proxy/v1beta/interactions/live")
    #expect(custom.capabilities?.conversation == .continuous)
    #expect(throws: AIError.self) { try model.getServerWebSocketConfig(intent: .transcription) }
    #expect(throws: AIError.self) { try model.getValidatedWebSocketConfig(token: "token", url: "") }
    let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "test-key"))
    #expect(try provider.realtimeModel("test-model", api: .live) is GoogleRealtimeModel)
    #expect(throws: AIError.self) { try provider.realtimeModel("test-model", api: .live, conversation: .continuous) }
}

@Test func interactionsRealtimeCreateAndUpdate() async throws {
    let model = try interactions()
    let parameters: JSONValue = ["type": "object", "properties": ["location": ["type": "string"]], "required": ["location"]]
    let tool = AIRealtimeToolDefinition(name: "get_weather", description: "Get the weather.", parameters: parameters)
    let config = AIRealtimeSessionConfiguration(instructions: "Be brief.", voice: "Kore",
        inputAudioFormat: .init(type: "audio/pcm", rate: 24000), outputAudioFormat: .init(type: "audio/pcm", rate: 24000),
        turnDetection: .init(type: .disabled), tools: [tool], providerOptions: [
            "google": ["language": "en-US", "googleSearch": true, "thinkingConfig": ["thinkingLevel": "low"]]
        ])
    let create: JSONValue = [
        "event_type": "interaction.create", "model": "test-model", "store": false, "system_instruction": "Be brief.",
        "tools": [["type": "function", "name": "get_weather", "description": "Get the weather.", "parameters": parameters], ["type": "google_search"]],
        "generation_config": ["speech_config": [["voice": "Kore", "language": "en-US"]], "thinking_level": "low",
                              "audio_config": ["vad_mode": "manual", "input_stream": "audio/pcm;rate=24000"]]
    ]
    #expect(try model.buildValidatedSessionConfig(config) == create)
    #expect(try await model.serializeClientEvent(.sessionUpdate(config)) == .json(create))
    #expect(try await model.serializeClientEvent(.inputAudioClear) == .json(["event_type": "input.audio.activity_start"]))
    #expect(try await model.serializeClientEvent(.inputAudioCommit) == .json(["event_type": "input.audio.activity_end"]))
    #expect(try await model.serializeClientEvent(.inputAudioAppend(audio: "abc")) == .json(["event_type": "input.audio.append", "data": "abc"]))
    #expect(try await model.serializeClientEvent(.inputVideoAppend(frame: "frame", mediaType: "image/jpeg")) == .json(["event_type": "input.video.append", "mime_type": "image/jpeg", "data": "frame"]))
    #expect(try await model.serializeClientEvent(.sessionUpdate(.init(instructions: "Hi", tools: []))) ==
            .json(["event_type": "interaction.update", "system_instruction": "Hi", "tools": [["type": "google_search"]]]))
    #expect(try await model.serializeClientEvent(.sessionUpdate(.init())) == nil)
    #expect(try await model.serializeClientEvent(.sessionClose()) == .json(["event_type": "interaction.complete"]))
    #expect(try await model.serializeClientEvent(.responseCancel) == nil)
    await #expect(throws: AIError.self) { try await model.serializeClientEvent(.sessionUpdate(.init(voice: "other"))) }
}

@Test func interactionsRealtimeTurnDetectionAndContinuousRestrictions() async throws {
    let model = try interactions()
    let tuning = AIRealtimeSessionConfiguration(turnDetection: .init(type: .serverVAD, silenceDurationMilliseconds: 500, prefixPaddingMilliseconds: 300))
    #expect(try model.buildValidatedSessionConfig(tuning)["generation_config"]?["audio_config"] == ["silence_duration_ms": 500, "prefix_padding_ms": 300])
    #expect(try model.buildValidatedSessionConfig(.init(inputAudioFormat: .init(type: "audio/pcm"))) == ["event_type": "interaction.create", "model": "test-model", "store": false])
    #expect(throws: AIError.self) { try model.buildValidatedSessionConfig(.init(providerOptions: ["google": ["thinkingConfig": ["thinkingLevel": "wrong"]]])) }
    #expect(throws: AIError.self) { try model.buildValidatedSessionConfig(.init(outputAudioFormat: .init(type: "audio/pcm", rate: 16000))) }
    let continuous = try interactions(.continuous)
    #expect(throws: AIError.self) { try continuous.buildValidatedSessionConfig(tuning) }
    #expect(throws: AIError.self) { try continuous.buildValidatedSessionConfig(.init(turnDetection: .init(type: .disabled))) }
    await #expect(throws: AIError.self) { try await continuous.serializeClientEvent(.conversationItemCreate(.textMessage(text: "Hello"))) }
    #expect(try await model.serializeClientEvent(.conversationItemCreate(.textMessage(text: "Hello"))) ==
            .json(["event_type": "input", "content": [["type": "text", "text": "Hello"]]]))
    _ = try await continuous.serializeClientEvent(.sessionUpdate(.init(providerOptions: ["google": ["googleSearch": true]])))
    #expect(try await continuous.serializeClientEvent(.sessionUpdate(.init(tools: []))) == .json(["event_type": "interaction.update", "tools": []]))
}

@Test(arguments: [AIRealtimeConversationMode.turnBased, .continuous])
func interactionsRealtimeInputAndAutomaticTurns(_ mode: AIRealtimeConversationMode) async throws {
    let model = try interactions(mode)
    #expect(try await model.serializeClientEvent(.sessionUpdate(.init())) ==
        .json(["event_type": "interaction.create", "model": "test-model", "store": false]))
    #expect(try await model.serializeClientEvent(.inputAudioAppend(audio: "AA==")) ==
        .json(["event_type": "input.audio.append", "data": "AA=="]))
    #expect(try await model.serializeClientEvent(.inputVideoAppend(frame: "jpeg", mediaType: "image/jpeg", eventID: "frame-1")) ==
        .json(["event_type": "input.video.append", "mime_type": "image/jpeg", "data": "jpeg"]))
    for command: AIRealtimeClientEvent in [.inputAudioCommit, .inputAudioClear, .responseCreate(), .responseCancel,
        .conversationItemTruncate(itemID: "i", contentIndex: 0, audioEndMilliseconds: 10)] {
        #expect(try await model.serializeClientEvent(command) == nil)
    }
    for unsupported: AIRealtimeClientEvent in [.sessionStart(.init()), .inputAudioMute(), .inputAudioUnmute(),
        .contextAppend(content: "x", delegationID: nil), .conversationItemCreate(.audioMessage(audio: "AA=="))] {
        await #expect(throws: AIError.self) { try await model.serializeClientEvent(unsupported) }
    }
    #expect(try await model.serializeClientEvent(.sessionClose()) == .json(["event_type": "interaction.complete"]))
}

@Test func interactionsRealtimeSettingsAndToolUpdates() async throws {
    let model = try interactions()
    let parameters: JSONValue = ["type": "object", "properties": ["location": ["type": "string"]], "required": ["location"]]
    let tool = AIRealtimeToolDefinition(name: "get_weather", description: "Get the weather.", parameters: parameters)
    let wire: JSONValue = ["type": "function", "name": "get_weather", "description": "Get the weather.", "parameters": parameters]
    _ = try await model.serializeClientEvent(.sessionUpdate(.init(instructions: "A", tools: [tool])))
    #expect(try await model.serializeClientEvent(.sessionUpdate(.init(providerOptions: ["google": ["googleSearch": true]]))) ==
        .json(["event_type": "interaction.update", "tools": [wire, ["type": "google_search"]]]))
    for change: AIRealtimeSessionConfiguration in [.init(voice: "Puck"), .init(turnDetection: .init(type: .disabled)),
        .init(providerOptions: ["google": ["language": "en-GB"]])] {
        await #expect(throws: AIError.self) { try await model.serializeClientEvent(.sessionUpdate(change)) }
    }
    #expect(throws: AIError.self) { try model.buildValidatedSessionConfig(.init(inputAudioFormat: .init(type: "audio/pcmu"))) }
    #expect(throws: AIError.self) { try model.buildValidatedSessionConfig(.init(providerOptions: ["google": ["thinkingConfig": ["thinkingLevel": "max"]]])) }
    let continuous = try interactions(.continuous)
    _ = try await continuous.serializeClientEvent(.sessionUpdate(.init(instructions: "A", providerOptions: ["google": ["googleSearch": true]])))
    #expect(try await continuous.serializeClientEvent(.sessionUpdate(.init(instructions: "A", tools: [tool]))) ==
        .json(["event_type": "interaction.update", "tools": [wire]]))
    await #expect(throws: AIError.self) { try await continuous.serializeClientEvent(.sessionUpdate(.init(instructions: "B"))) }
    let other = try interactions(.continuous)
    _ = try await other.serializeClientEvent(.sessionUpdate(.init()))
    await #expect(throws: AIError.self) { try await other.serializeClientEvent(.sessionUpdate(.init(providerOptions: ["google": ["googleSearch": true]]))) }
}

@Test func interactionsRealtimeFunctionOutputs() async throws {
    let model = try interactions()
    for (output, expected): (String, JSONValue) in [(#"{"temperature":"66F"}"#, ["temperature": "66F"]),
        ("sunny", ["output": "sunny"]), ("[1,2]", ["output": [1, 2]]), ("42", ["output": 42])] {
        let item = AIRealtimeConversationItem.functionCallOutput(callID: "call-1", name: "get_weather", output: output)
        #expect(try await model.serializeClientEvent(.conversationItemCreate(item)) ==
            .json(["event_type": "function_result", "call_id": "call-1", "name": "get_weather", "is_error": false, "result": expected]))
    }
}

@Test func interactionsRealtimeFunctionsAndSessionEvents() async throws {
    let model = try interactions()
    let connected: JSONValue = ["event_type": "interaction.connected"]
    #expect(model.parseServerEvent(connected) == [.sessionCreated(sessionID: nil, raw: connected)])
    let created: JSONValue = ["event_type": "interaction.created", "interaction": ["id": "i1"]]
    #expect(model.parseServerEvent(created) == [.sessionCreated(sessionID: "i1", raw: created), .sessionStarted(sessionID: "i1", delegationMode: nil, raw: created)])
    let call: JSONValue = ["event_type": "function_call", "name": "get_weather", "call_id": "call_1", "arguments": ["location": "Berlin"]]
    let args = #"{"location":"Berlin"}"#
    #expect(model.parseServerEvent(call) == [
        .responseCreated(responseID: "google-resp-1", raw: call),
        .functionCallArgumentsDelta(responseID: "google-resp-1", itemID: "google-item-1", callID: "call_1", delta: args, raw: call),
        .functionCallArgumentsDone(responseID: "google-resp-1", itemID: "google-item-1", callID: "call_1", name: "get_weather", arguments: args, raw: call)
    ])
    #expect(try await model.serializeClientEvent(.conversationItemCreate(.functionCallOutput(callID: "call_1", name: nil, output: "sunny"))) ==
            .json(["event_type": "function_result", "call_id": "call_1", "name": "get_weather", "is_error": false, "result": ["output": "sunny"]]))
    #expect(try await model.serializeClientEvent(.conversationItemCreate(.functionCallOutput(callID: "other", name: nil, output: args))) ==
            .json(["event_type": "function_result", "call_id": "other", "is_error": false, "result": ["location": "Berlin"]]))
    for raw: JSONValue in [["event_type": "interaction.completed", "interaction": ["status": "requires_continuation"]], ["event_type": "interaction.requires_reconnection"]] {
        #expect(model.parseServerEvent(raw) == [.custom(rawType: try #require(raw["event_type"]?.stringValue), raw: raw)])
    }
}

@Test func interactionsRealtimeCloseAndContinuationEvents() throws {
    let model = try interactions()
    let start: JSONValue = ["event_type": "interaction.status_update", "status": "in_progress"]
    let idle: JSONValue = ["event_type": "interaction.status_update", "status": "idle"]
    for status in ["completed", "failed", "cancelled", "incomplete", "queued", "requires_continuation"] {
        let parser = model.createServerEventParser()
        #expect(parser(start) == [.responseCreated(responseID: "google-resp-1", raw: start)])
        let raw: JSONValue = ["event_type": "interaction.status_update", "status": .string(status)]
        if status == "queued" || status == "requires_continuation" {
            #expect(parser(raw) == [.custom(rawType: "interaction.status_update", raw: raw)])
            #expect(parser(idle) == [.responseDone(responseID: "google-resp-1", status: "completed", raw: idle)])
        } else {
            #expect(parser(raw) == [.responseDone(responseID: "google-resp-1", status: status, raw: raw)])
        }
    }
    for kind in ["interaction.completed", "interaction.cancelled", "interaction.canceled"] {
        let parser = model.createServerEventParser()
        _ = parser(["event_type": "output.audio.append", "data": "AA"])
        let reason = kind == "interaction.completed" ? "completed" : "cancelled"
        let raw: JSONValue = ["event_type": .string(kind), "interaction": ["id": "int-1", "status": .string(reason)]]
        #expect(parser(raw) == [
            .audioDone(responseID: "google-resp-1", itemID: "google-item-1", raw: raw),
            .responseDone(responseID: "google-resp-1", status: reason, raw: raw),
            .sessionClosed(sessionID: "int-1", usage: .init(seconds: 0), reason: reason, raw: raw)
        ])
    }
    for (raw, message, code): (JSONValue, String, String?) in [
        (["event_type": "error", "error": ["code": 400, "message": "Bad request"]], "Bad request", "400"),
        (["event_type": "error", "code": "invalid_request", "message": "Oops"], "Oops", "invalid_request"),
        (["event_type": "error"], "Gemini Live Interactions error", nil)
    ] {
        #expect(model.parseServerEvent(raw) == [.error(message: message, code: code, raw: raw)])
    }
    for raw: JSONValue in [idle, ["event_type": "interaction.status_update", "status": "waiting"],
        ["event_type": "output.something", "value": 1], [:], ["event_type": "usage_update", "usage": ["tokens": 3]]] {
        #expect(model.parseServerEvent(["events": [raw]]) == [.custom(rawType: raw["event_type"]?.stringValue ?? "unknown", raw: raw)])
    }
}

@Test func interactionsRealtimeContinuousTranscriptsAndUsageReset() throws {
    let model = try interactions(.continuous)
    let frames: [JSONValue] = [
        ["event_type": "output.audio.start"], ["event_type": "output.audio.append", "data": "AAAA"],
        ["event_type": "output.transcript.start", "transcript_id": "t1", "source": "model"],
        ["event_type": "output.transcript.delta", "transcript_id": "t1", "text": "Hi"],
        ["event_type": "output.transcript.stop", "transcript_id": "t1"],
        ["event_type": "output.transcript.delta", "transcript_id": "t2", "source": "user", "text": "Yo"],
        ["event_type": "output.audio.stop"], ["event_type": "function_call", "call_id": "c1", "name": "f", "arguments": [:]]
    ]
    #expect(model.parseServerEvent(["events": .array(frames)]) == [
        .custom(rawType: "output.audio.start", raw: frames[0]), .audioChunk(delta: "AAAA", raw: frames[1]),
        .custom(rawType: "output.transcript.start", raw: frames[2]),
        .audioTranscriptDelta(responseID: "google-resp-0", itemID: "google-transcript-t1", delta: "Hi", raw: frames[3]),
        .audioTranscriptDone(responseID: "google-resp-0", itemID: "google-transcript-t1", transcript: "Hi", raw: frames[4]),
        .inputTranscriptionCompleted(itemID: "google-input-t2", transcript: "Yo", raw: frames[5]),
        .custom(rawType: "output.audio.stop", raw: frames[6]),
        .functionCallArgumentsDelta(responseID: "google-resp-0", itemID: "google-item-0", callID: "c1", delta: "{}", raw: frames[7]),
        .functionCallArgumentsDone(responseID: "google-resp-0", itemID: "google-item-0", callID: "c1", name: "f", arguments: "{}", raw: frames[7])
    ])
    let start: JSONValue = ["event_type": "interaction.status_update", "status": "in_progress"]
    let idle: JSONValue = ["event_type": "interaction.status_update", "status": "idle"]
    let usage: JSONValue = ["event_type": "usage_update", "total_input_tokens": 7, "total_output_tokens": 3]
    #expect(model.parseServerEvent(usage).first?.usage == .init(inputTokens: 7, outputTokens: 3))
    #expect(model.parseServerEvent(start) == [.responseCreated(responseID: "google-resp-1", raw: start)])
    #expect(model.parseServerEvent(usage) == [.custom(rawType: "usage_update", raw: usage)])
    #expect(model.parseServerEvent(idle).first?.usage == .init(inputTokens: 7, outputTokens: 3))
    _ = model.parseServerEvent(start)
    #expect(model.parseServerEvent(idle) == [.responseDone(responseID: "google-resp-2", status: "completed", raw: idle)])
}

@Test func interactionsRealtimeTurnBatchesAndUsage() throws {
    let model = try interactions()
    let start: JSONValue = ["event_type": "output.audio.append", "data": "abc"]
    let delta: JSONValue = ["event_type": "output.transcript.delta", "transcript_id": "t", "text": "Hi"]
    let stop: JSONValue = ["event_type": "output.transcript.stop", "transcript_id": "t"]
    let end: JSONValue = ["event_type": "interaction.status_update", "status": "idle"]
    let tokens: JSONValue = ["event_type": "usage_update", "usage": [
        "total_input_tokens": 100, "total_output_tokens": 40, "total_thought_tokens": 5, "total_tool_use_tokens": 3, "total_cached_tokens": 20,
        "input_tokens_by_modality": [["modality": "AUDIO", "tokens": 70], ["modality": "TEXT", "tokens": 25], ["modality": "IMAGE", "tokens": 5]],
        "output_tokens_by_modality": [["modality": "audio", "tokens": 40]], "cached_tokens_by_modality": [["modality": "TEXT", "tokens": 20]]
    ]]
    let extra: JSONValue = ["event_type": "usage_update", "usage": ["total_input_tokens": 10, "total_output_tokens": 2]]
    let events = model.parseServerEvent(["events": [start, delta, stop, tokens, extra, end]])
    #expect(Array(events.prefix(4)) == [
        .responseCreated(responseID: "google-resp-1", raw: start),
        .audioDelta(responseID: "google-resp-1", itemID: "google-item-1", delta: "abc", raw: start),
        .audioTranscriptDelta(responseID: "google-resp-1", itemID: "google-item-1", delta: "Hi", raw: delta),
        .audioTranscriptDone(responseID: "google-resp-1", itemID: "google-item-1", transcript: "Hi", raw: stop)
    ])
    #expect(events.dropLast().last == .audioDone(responseID: "google-resp-1", itemID: "google-item-1", raw: end))
    #expect(events.last?.usage == .init(inputTokens: 113, outputTokens: 47, cachedInputTokens: 20, inputTextTokens: 25, inputAudioTokens: 70, outputAudioTokens: 40, cachedInputTextTokens: 20))
    #expect(model.parseServerEvent(["events": []]).isEmpty)
    #expect(model.createServerEventParser()(start).first == .responseCreated(responseID: "google-resp-1", raw: start))
    #expect(model.parseServerEvent(start).first == .responseCreated(responseID: "google-resp-2", raw: start))
}

@Test func interactionsRealtimeContinuousAudioAndSessionTime() throws {
    let model = try interactions(.continuous)
    let audio: JSONValue = ["event_type": "output.audio.append", "data": "abc"]
    let interrupted: JSONValue = ["event_type": "output.interrupted"]
    let usage: JSONValue = ["event_type": "interaction.status_update", "status": "idle", "usage": ["total_audio_seconds": 30, "total_audio_video_seconds": 12.5, "total_thought_tokens": 100]]
    let closed: JSONValue = ["event_type": "interaction.completed", "interaction": ["id": "id", "usage": ["total_audio_seconds": 60]]]
    #expect(model.parseServerEvent(["events": [audio, interrupted, usage, closed]]) == [
        .audioChunk(delta: "abc", raw: audio), .speechStarted(itemID: nil, raw: interrupted),
        .sessionUsage(usage: .init(seconds: 42.5), contextWindowUsageRatio: nil, raw: usage),
        .sessionClosed(sessionID: "id", usage: .init(seconds: 60), reason: "completed", raw: closed)
    ])
}

@Test func interactionsRealtimeSpokenTurnRetainsEachRawFrame() throws {
    let model = try interactions()
    let frames: [JSONValue] = [
        ["event_type": "interaction.status_update", "status": "in_progress"],
        ["event_type": "output.transcript.start", "transcript_id": "u1", "source": "user"],
        ["event_type": "output.transcript.delta", "transcript_id": "u1", "source": "user", "text": "Hi ", "transcription_type": "interim"],
        ["event_type": "output.transcript.delta", "transcript_id": "u1", "source": "user", "text": "Hi"],
        ["event_type": "output.transcript.delta", "transcript_id": "u1", "source": "user", "text": " there"],
        ["event_type": "output.transcript.stop", "transcript_id": "u1"],
        ["event_type": "output.audio.start", "mime_type": "audio/pcm;rate=24000"],
        ["event_type": "output.audio.append", "mime_type": "audio/pcm;rate=24000", "data": "AAAA"],
        ["event_type": "output.transcript.start", "transcript_id": "m1", "source": "model"],
        ["event_type": "output.transcript.delta", "transcript_id": "m1", "text": "Hello"],
        ["event_type": "output.transcript.stop", "transcript_id": "m1"],
        ["event_type": "output.audio.stop"], ["event_type": "interaction.status_update", "status": "idle"]
    ]
    let expected: [AIRealtimeServerEvent] = [
        .responseCreated(responseID: "google-resp-1", raw: frames[0]),
        .custom(rawType: "output.transcript.start", raw: frames[1]),
        .custom(rawType: "output.transcript.delta", raw: frames[2]),
        .inputTranscriptionCompleted(itemID: "google-input-u1", transcript: "Hi", raw: frames[3]),
        .inputTranscriptionCompleted(itemID: "google-input-u1", transcript: "Hi there", raw: frames[4]),
        .inputTranscriptionCompleted(itemID: "google-input-u1", transcript: "Hi there", raw: frames[5]),
        .custom(rawType: "output.audio.start", raw: frames[6]),
        .audioDelta(responseID: "google-resp-1", itemID: "google-item-1", delta: "AAAA", raw: frames[7]),
        .custom(rawType: "output.transcript.start", raw: frames[8]),
        .audioTranscriptDelta(responseID: "google-resp-1", itemID: "google-item-1", delta: "Hello", raw: frames[9]),
        .audioTranscriptDone(responseID: "google-resp-1", itemID: "google-item-1", transcript: "Hello", raw: frames[10]),
        .audioDone(responseID: "google-resp-1", itemID: "google-item-1", raw: frames[11]),
        .responseDone(responseID: "google-resp-1", status: "completed", raw: frames[12])
    ]
    let first = model.createServerEventParser(), second = model.createServerEventParser()
    #expect(first(["events": .array(frames)]) == expected)
    #expect(frames.flatMap(second) == expected)
    #expect(model.parseServerEvent(frames[12]) == [.custom(rawType: "interaction.status_update", raw: frames[12])])
}

@Test func interactionsRealtimeRejectsUnsupportedChangesWithFieldNames() async throws {
    let cases: [(AIRealtimeConversationMode, AIRealtimeSessionConfiguration, String)] = [
        (.turnBased, .init(voice: "Puck"), "voice"),
        (.turnBased, .init(turnDetection: .init(type: .disabled)), "turnDetection"),
        (.turnBased, .init(providerOptions: ["google": ["language": "en-GB"]]), "providerOptions.google.language"),
        (.continuous, .init(instructions: "B"), "instructions"),
        (.continuous, .init(providerOptions: ["google": ["googleSearch": true]]), "providerOptions.google.googleSearch")
    ]
    for (mode, change, field) in cases {
        let model = try interactions(mode)
        _ = try await model.serializeClientEvent(.sessionUpdate(.init()))
        let allowed = mode == .continuous ? "only custom function tools can be updated" : "only instructions and tools can be updated"
        await #expect(throws: AIError.invalidArgument(argument: "realtime",
            message: "Gemini Live Interactions API mid-session change of \(field); \(allowed)")) {
            try await model.serializeClientEvent(.sessionUpdate(change))
        }
        #expect(try await model.serializeClientEvent(.sessionUpdate(.init())) == nil)
    }
    let model = try interactions()
    #expect(throws: AIError.invalidArgument(argument: "realtime",
        message: "Gemini Live Interactions API input audio format audio/pcmu; use audio/pcm")) {
        try model.buildValidatedSessionConfig(.init(inputAudioFormat: .init(type: "audio/pcmu")))
    }
}
