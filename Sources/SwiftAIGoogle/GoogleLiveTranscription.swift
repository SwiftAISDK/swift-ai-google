import Foundation
import SwiftAIProvider
import SwiftAITransport
import SwiftAIProviderUtilities

func googleLiveAPIConnection(
    config: GoogleModelConfiguration, headers: [String: String], feature: String, abortSignal: AIAbortSignal?
) async throws -> any AIDuplexWebSocketConnection {
    var headers = normalizeHeaders(try await config.http.resolvedHeaders(headers))
    guard let key = headers.removeValue(forKey: "x-goog-api-key"), !key.isEmpty else {
        throw AIError.invalidArgument(argument: "apiKey", message: "Google Generative AI API key is required for streaming \(feature).")
    }
    let socketURL = try googleRealtimeURLString(config.baseURL, server: true)
    guard var components = URLComponents(string: socketURL) else { throw AIError.invalidURL(config.baseURL) }
    components.queryItems = (components.queryItems ?? []).filter { $0.name != "key" } + [URLQueryItem(name: "key", value: key)]
    guard let url = components.url else { throw AIError.invalidURL(config.baseURL) }
    return try await config.webSocketTransport.connect(.init(url: url, headers: headers, abortSignal: abortSignal))
}

@_spi(Vertex) public func googleLiveTranscriptionResult(
    connection: any AIDuplexWebSocketConnection, request: StreamingTranscriptionRequest, setup: JSONValue,
    providerID: String, serviceName: String, manualActivityDetection: Bool,
    finishGraceMilliseconds: Int, timestamp: Date, modelID: String, requestURL: String? = nil
) -> StreamingTranscriptionResult {
    let session = GeminiLiveTranscriptionSession(connection: connection, request: request, setup: setup,
        providerID: providerID, serviceName: serviceName, manualActivityDetection: manualActivityDetection,
        finishGraceMilliseconds: finishGraceMilliseconds)
    return .init(stream: session.makeStream(), requestMetadata: .init(body: setup, headers: request.headers, url: requestURL),
                 responseMetadata: .init(timestamp: timestamp, modelID: modelID), cancel: { Task { await session.cancel() } })
}

@_spi(Vertex) public func googleGeminiTranscriptionOptions(_ values: [String: JSONValue], namespaces: [String]) throws -> [String: JSONValue] {
    let resolved = try resolveProviderOptions(providerOptions: values, namespaces: namespaces, resolution: .first)
    let options = resolved.options ?? [:]
    let keys = Set(["languageCodes", "customVocabulary", "wordTimestamp", "diarization", "mode", "streaming"])
    for (key, value) in options where keys.contains(key) {
        let valid: Bool
        switch key {
        case "languageCodes", "customVocabulary": valid = value.arrayValue?.allSatisfy { $0.stringValue != nil } == true
        case "wordTimestamp", "diarization": valid = value.boolValue != nil
        case "mode": valid = value == "SMART" || value == "VERBATIM"
        case "streaming":
            let detection = value["automaticActivityDetection"]
            let disabled = detection?["disabled"]
            valid = value.objectValue != nil
                && (detection == nil || detection?.objectValue != nil)
                && (disabled == nil || disabled?.boolValue != nil)
        default: valid = true
        }
        if !valid { throw AIError.invalidArgument(argument: key, message: "Invalid Gemini transcription provider option '\(key)'.") }
    }
    return options.filter { keys.contains($0.key) }
}

@_spi(Vertex) public func googleTranscriptionOffset(_ value: String?) -> Double? {
    guard let value else { return nil }
    // Google duration offsets carry an `s` suffix. Preserve fractional seconds.
    let prefix = value.prefix { "0123456789+-.eE".contains($0) }
    guard let result = Double(prefix), result.isFinite else { return nil }
    return result
}

private actor GeminiLiveTranscriptionSession {
    typealias Continuation = AsyncThrowingStream<StreamingTranscriptionPart, Error>.Continuation
    let connection: any AIDuplexWebSocketConnection
    let request: StreamingTranscriptionRequest
    let setup: JSONValue
    let providerID: String
    let serviceName: String
    let finishGraceMilliseconds: Int
    let manualActivityDetection: Bool
    var continuation: Continuation?
    var eventTask: Task<Void, Never>?
    var audioTask: Task<Void, Never>?
    var finishTask: Task<Void, Never>?
    var abortRegistration: AIAbortHandlerRegistration?
    var finished = false
    var started = false
    var setupComplete = false
    var audioEnded = false
    var sentAudioBytes = 0
    var lastSpeechEndSeconds: Double?
    var segment = 0
    var buffer = ""
    var interim = ""
    var fullText = ""
    var language: String?
    var usage: [String: JSONValue]?

    init(connection: any AIDuplexWebSocketConnection, request: StreamingTranscriptionRequest, setup: JSONValue, providerID: String, serviceName: String, manualActivityDetection: Bool, finishGraceMilliseconds: Int) {
        self.connection = connection; self.request = request; self.setup = setup; self.providerID = providerID
        self.serviceName = serviceName
        self.manualActivityDetection = manualActivityDetection
        self.finishGraceMilliseconds = finishGraceMilliseconds
    }
    nonisolated func makeStream() -> AsyncThrowingStream<StreamingTranscriptionPart, Error> {
        AsyncThrowingStream { continuation in
            Task { await self.start(continuation) }
            continuation.onTermination = { termination in if case .cancelled = termination { Task { await self.cancel() } } }
        }
    }
    func start(_ continuation: Continuation) {
        guard !started else { continuation.finish(throwing: AIError.invalidArgument(argument: "stream", message: "A streaming transcription result can only be consumed once.")); return }
        guard !finished else { continuation.finish(); return }
        started = true; self.continuation = continuation
        abortRegistration = request.abortSignal?.addAbortHandler { [weak self, signal = request.abortSignal] reason in
            Task { await self?.fail(AIAbortError(reason: reason, reasonName: signal?.reasonName)) }
        }
        eventTask = Task { await consumeEvents() }
    }
    func cancel() { complete(error: nil) }
    func fail(_ error: Error) { complete(error: error) }
    private func complete(error: Error?) {
        guard !finished else { return }
        finished = true
        if let error { continuation?.finish(throwing: error) } else { continuation?.finish() }
        abortRegistration?.cancel(); abortRegistration = nil
        finishTask?.cancel(); audioTask?.cancel(); eventTask?.cancel()
        request.audio.cancelFromConsumer()
        Task { await connection.close(code: 1_000) }
    }
    private func completeSegment() {
        if buffer.isEmpty { buffer = interim }
        guard !buffer.isEmpty else { return }
        continuation?.yield(.transcriptFinal(id: "google-segment-\(segment)", text: buffer))
        fullText += fullText.isEmpty ? buffer : " " + buffer
        buffer = ""; interim = ""; segment += 1
    }
    private func finish() {
        guard !finished else { return }
        completeSegment()
        let metadata: [String: JSONValue] = usage.map { ["google": .object(["usageMetadata": .object($0)])] } ?? [:]
        continuation?.yield(.finish(.init(text: fullText, language: language, providerMetadata: metadata, usage: usage)))
        complete(error: nil)
    }
    private func scheduleFinish() {
        guard audioEnded && !finished else { return }
        finishTask?.cancel()
        let delay = UInt64(max(0, finishGraceMilliseconds)) * 1_000_000
        finishTask = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: delay); await self?.finish() } catch { }
        }
    }
    private var hasTranscribedSentAudio: Bool {
        guard let lastSpeechEndSeconds, buffer.isEmpty, interim.isEmpty else { return false }
        // 16 kHz, 16-bit PCM, with a 250 ms tolerance on the server VAD offset.
        return lastSpeechEndSeconds >= Double(sentAudioBytes) / 32_000 - 0.25
    }
    private func send(_ value: JSONValue) async throws { try await connection.send(text: String(decoding: try encodeJSONBody(value), as: UTF8.self)) }
    private func sendAudio() async {
        do {
            if manualActivityDetection { try await send(["realtimeInput": ["activityStart": [:]]]) }
            for try await chunk in request.audio {
                if finished { return }
                sentAudioBytes += chunk.count
                try await send(.object(["realtimeInput": .object(["audio": .object(["data": .string(chunk.base64EncodedString()), "mimeType": "audio/pcm;rate=16000"])])]))
            }
            guard !finished else { return }
            let end: JSONValue = manualActivityDetection ? ["activityEnd": [:]] : ["audioStreamEnd": true]
            try await send(["realtimeInput": end])
            guard !finished else { return }
            audioEnded = true
            if hasTranscribedSentAudio { finish() } else { scheduleFinish() }
        } catch { if !finished { fail(error) } }
    }
    private func consumeEvents() async {
        do {
            for try await event in connection.events {
                if finished { return }
                switch event {
                case .opened:
                    continuation?.yield(.streamStart(warnings: []))
                    try await send(.object(["setup": setup]))
                case let .message(message):
                    let text: String
                    switch message { case let .text(value): text = value; case let .binary(data): text = String(decoding: data, as: UTF8.self) }
                    guard let raw = try? secureJSONParse(text) else { continue }
                    if request.includeRawChunks { continuation?.yield(.raw(raw)) }
                    if let error = raw["error"], error != .null { fail(AIStreamingTranscriptionError(provider: providerID, message: error["message"]?.stringValue ?? "\(serviceName) API error", rawValue: raw)); return }
                    if let acknowledged = raw["setupComplete"], acknowledged != .null, !setupComplete {
                        setupComplete = true; audioTask = Task { await sendAudio() }
                    }
                    if let value = raw["usageMetadata"]?.objectValue { usage = value }
                    if let activity = raw["voiceActivity"], let type = activity["type"]?.stringValue {
                        lastSpeechEndSeconds = type == "ACTIVITY_END"
                            ? googleTranscriptionOffset(activity["audioOffset"]?.stringValue) ?? 0
                            : nil
                    }
                    let content = raw["serverContent"]
                    if let text = content?["interimInputTranscription"]?["text"]?.stringValue, !text.isEmpty {
                        scheduleFinish(); interim = text
                        continuation?.yield(.transcriptPartial(id: "google-segment-\(segment)", text: text))
                    }
                    if let transcription = content?["inputTranscription"] ?? raw["inputTranscription"], transcription != .null {
                        if let value = transcription["languageCode"]?.stringValue { language = value }
                        if let text = transcription["text"]?.stringValue, !text.isEmpty {
                            scheduleFinish(); interim = ""; buffer += text
                            continuation?.yield(.transcriptDelta(id: "google-segment-\(segment)", delta: text))
                        }
                        if transcription["finished"] == true { completeSegment() }
                    }
                    if content?["generationComplete"] == true || content?["turnComplete"] == true { completeSegment() }
                    let status = content?["interactionStatus"]?.stringValue
                    if audioEnded && (status == "IDLE" || status == "REQUIRES_ACTION" || (content?["turnComplete"] == true && status == nil) || hasTranscribedSentAudio) { finish(); return }
                case let .closed(metadata):
                    if audioEnded { finish() }
                    else { fail(AIStreamingTranscriptionError(provider: providerID, message: "\(serviceName) transcription WebSocket closed unexpectedly before finishing (code \(metadata.code)).", closeMetadata: metadata)) }
                    return
                }
            }
            if !finished { if audioEnded { finish() } else { fail(AIStreamingTranscriptionError(provider: providerID, message: "\(serviceName) transcription stream ended before audio completed.")) } }
        } catch { if !finished { fail(error) } }
    }
}
