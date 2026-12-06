import Foundation
import SwiftAIProvider
import SwiftAITransport

public struct GoogleSpeechTranslationModel: SpeechTranslationModel {
    public let modelID: String
    public var providerID: String {
        let suffix = ".generative-ai"
        let root = config.providerID.hasSuffix(suffix) ? String(config.providerID.dropLast(suffix.count)) : config.providerID
        return root + ".speech-translation"
    }
    private let config: GoogleModelConfiguration
    private let finishGraceMilliseconds: Double

    init(modelID: String, config: GoogleModelConfiguration, finishGraceMilliseconds: Double = 1_000) {
        self.modelID = modelID
        self.config = config
        self.finishGraceMilliseconds = finishGraceMilliseconds
    }

    public func stream(_ request: SpeechTranslationRequest) async throws -> SpeechTranslationModelResult {
        do {
            try request.abortSignal?.throwIfAborted()
            guard !request.targetLanguage.isEmpty else {
                throw AIError.invalidArgument(argument: "targetLanguage", message: "A target language is required for \(modelID).")
            }
            guard request.inputAudioFormat.mediaType == "audio/pcm",
                  request.inputAudioFormat.sampleRate == nil || request.inputAudioFormat.sampleRate == 16_000 else {
                throw AIError.invalidArgument(argument: "inputAudioFormat", message: "Gemini Live translation supports 16kHz 16-bit PCM input audio.")
            }
            let options = request.providerOptions["google"]
            guard options == nil || options == .null || options?.objectValue != nil else {
                throw AIError.invalidArgument(argument: "providerOptions.google", message: "Expected an object.")
            }
            let echo = options?["echoTargetLanguage"]
            if let echo, echo != .null, echo.boolValue == nil {
                throw AIError.invalidArgument(argument: "providerOptions.google.echoTargetLanguage", message: "Expected a boolean.")
            }
            var warnings: [AIWarning] = []
            if request.sourceLanguage != nil {
                warnings.append(AIWarning(type: "unsupported", feature: "sourceLanguage",
                                          message: "The Gemini Live translation API auto-detects the source language and does not accept a source language."))
            }
            if request.outputAudioFormat != nil {
                warnings.append(AIWarning(type: "unsupported", feature: "outputAudioFormat",
                                          message: "The Gemini Live API always outputs 24kHz 16-bit PCM audio and does not accept an output audio format."))
            }
            let modelPath = modelID.contains("/") ? modelID : "models/\(modelID)"
            let setup: JSONValue = ["model": .string(modelPath), "generationConfig": [
                "responseModalities": ["AUDIO"],
                "translationConfig": .object(["targetLanguageCode": .string(request.targetLanguage),
                                              "echoTargetLanguage": echo?.boolValue.map(JSONValue.bool)])
            ], "inputAudioTranscription": [:], "outputAudioTranscription": [:]]
            let connection = try await googleLiveAPIConnection(
                config: config, headers: request.headers, feature: "translation", abortSignal: request.abortSignal
            )
            let session = GoogleSpeechTranslationSession(request: request, setup: setup, warnings: warnings, connection: connection,
                                                         finishGraceMilliseconds: finishGraceMilliseconds)
            return SpeechTranslationModelResult(
                stream: await session.start(),
                requestMetadata: AIRequestMetadata(body: setup, headers: request.headers),
                responseMetadata: AIResponseMetadata(timestamp: Date(), modelID: modelID),
                cancel: { Task { await session.cancel() } }
            )
        } catch {
            request.audio.cancelFromConsumer()
            throw error
        }
    }
}

private actor GoogleSpeechTranslationSession {
    private let outputFormat = AIStreamingAudioFormat(mediaType: "audio/pcm", sampleRate: 24_000)
    private let request: SpeechTranslationRequest
    private let setup: JSONValue
    private let warnings: [AIWarning]
    private let connection: any AIDuplexWebSocketConnection
    private let finishGraceMilliseconds: Double
    private var continuation: AsyncThrowingStream<SpeechTranslationPart, Error>.Continuation?
    private var events: Task<Void, Never>?
    private var audio: Task<Void, Never>?
    private var finishTimer: Task<Void, Never>?
    private var abort: AIAbortHandlerRegistration?
    private var source = ""
    private var translation = ""
    private var sourceTurn = ""
    private var translationTurn = ""
    private var turn = 0
    private var audioEnded = false
    private var openTurn = false
    private var sawTurnComplete = false
    private var trailingSilence: Double = 0
    private var usage: [String: Int] = [:]
    private var opened = false
    private var finished = false

    init(
        request: SpeechTranslationRequest, setup: JSONValue, warnings: [AIWarning],
        connection: any AIDuplexWebSocketConnection, finishGraceMilliseconds: Double
    ) {
        self.request = request
        self.setup = setup
        self.warnings = warnings
        self.connection = connection
        self.finishGraceMilliseconds = finishGraceMilliseconds
    }

    func start() -> AsyncThrowingStream<SpeechTranslationPart, Error> {
        let pipe = AsyncThrowingStream<SpeechTranslationPart, Error>.makeStream()
        continuation = pipe.continuation
        pipe.continuation.onTermination = { [weak self] termination in
            if case .cancelled = termination { Task { await self?.cancel() } }
        }
        abort = request.abortSignal?.addAbortHandler { [weak self, weak signal = request.abortSignal] reason in
            Task { await self?.stop(error: AIAbortError(reason: reason, reasonName: signal?.reasonName)) }
        }
        events = Task { await receive() }
        return pipe.stream
    }

    func cancel() async { await stop() }

    private var itemID: String { "google-item-\(turn)" }

    private func receive() async {
        do {
            for try await event in connection.events {
                guard !finished else { return }
                switch event {
                case .opened:
                    guard !opened else { continue }
                    opened = true
                    continuation?.yield(.streamStart(warnings: warnings))
                    try await send(["setup": setup])
                case let .message(message):
                    let data: Data
                    switch message {
                    case let .text(text): data = Data(text.utf8)
                    case let .binary(bytes): data = bytes
                    }
                    if let raw = try? decodeJSONBody(data) { try await handle(raw) }
                case let .closed(close):
                    if finishTimer != nil { await finish(); return }
                    throw AISpeechTranslationStreamError("Google Live translation WebSocket closed unexpectedly before finishing", closeMetadata: close)
                }
            }
            if !finished { throw AISpeechTranslationStreamError("Google Live translation WebSocket closed unexpectedly before finishing (code unknown).") }
        } catch { await stop(error: error) }
    }

    private func handle(_ raw: JSONValue) async throws {
        if request.includeRawChunks { continuation?.yield(.raw(raw)) }
        if let error = raw["error"], error != .null {
            throw AISpeechTranslationStreamError(error["message"]?.stringValue ?? "Google Live API error")
        }
        if let acknowledgement = raw["setupComplete"], acknowledgement != .null, opened, audio == nil {
            audio = Task { await sendAudio() }
        }
        if let metadata = raw["usageMetadata"] {
            for (key, name) in [("promptTokensDetails", "inputAudioTokens"), ("responseTokensDetails", "outputAudioTokens")] {
                for detail in metadata[key]?.arrayValue ?? [] where detail["modality"] == "AUDIO" {
                    if let count = detail["tokenCount"]?.intValue { usage[name, default: 0] += count }
                }
            }
        }
        let content = raw["serverContent"]
        if let text = (content?["inputTranscription"] ?? raw["inputTranscription"])?["text"]?.stringValue, !text.isEmpty {
            turnActivity()
            sourceTurn += text
            continuation?.yield(.sourceTranscriptDelta(id: itemID, delta: text))
        }
        for part in content?["modelTurn"]?["parts"]?.arrayValue ?? [] {
            guard let encoded = part["inlineData"]?["data"]?.stringValue,
                  let bytes = Data(base64Encoded: encoded), !bytes.isEmpty else { continue }
            continuation?.yield(.audio(id: itemID, audio: bytes, format: outputFormat))
            if audioEnded, let silence = googleTranslationSilenceMilliseconds(bytes) {
                trailingSilence += silence
                if trailingSilence >= finishGraceMilliseconds { await finish(); return }
            } else {
                turnActivity()
            }
        }
        if let text = content?["outputTranscription"]?["text"]?.stringValue, !text.isEmpty {
            turnActivity()
            translationTurn += text
            continuation?.yield(.outputTextDelta(id: itemID, delta: text))
        }
        if content?["turnComplete"] == true {
            completeTurn()
            openTurn = false
            sawTurnComplete = true
            if audioEnded { scheduleFinish() }
        }
    }

    private func sendAudio() async {
        do {
            for try await chunk in request.audio {
                guard !finished else { return }
                try await send(["realtimeInput": ["audio": [
                    "data": .string(chunk.base64EncodedString()), "mimeType": "audio/pcm;rate=16000"
                ]]])
            }
            guard !finished else { return }
            audioEnded = true
            try await send(["realtimeInput": ["audioStreamEnd": true]])
            if sawTurnComplete, !openTurn { scheduleFinish() }
        } catch { await stop(error: error) }
    }

    private func send(_ value: JSONValue) async throws {
        try await connection.send(text: String(decoding: encodeJSONBody(value), as: UTF8.self))
    }

    private func turnActivity() {
        openTurn = true
        trailingSilence = 0
        finishTimer?.cancel()
        finishTimer = nil
    }

    private func completeTurn() {
        if !sourceTurn.isEmpty {
            continuation?.yield(.sourceTranscriptFinal(id: itemID, text: sourceTurn))
            source += sourceTurn
            sourceTurn = ""
        }
        if !translationTurn.isEmpty {
            continuation?.yield(.outputTextFinal(id: itemID, text: translationTurn))
            translation += translationTurn
            translationTurn = ""
        }
        turn += 1
    }

    private func scheduleFinish() {
        guard !finished, finishTimer == nil else { return }
        finishTimer = Task {
            do { try await Task.sleep(nanoseconds: UInt64(finishGraceMilliseconds * 1_000_000)) }
            catch { return }
            await finish()
        }
    }

    private func finish() async {
        guard !finished else { return }
        if !sourceTurn.isEmpty || !translationTurn.isEmpty { completeTurn() }
        continuation?.yield(.finish(.init(sourceText: source, outputText: translation,
                                          usage: usage.isEmpty ? nil : usage.mapValues { .number(Double($0)) })))
        await stop()
    }

    private func stop(error: (any Error)? = nil) async {
        guard !finished else { return }
        finished = true
        abort?.cancel()
        request.audio.cancelFromConsumer()
        audio?.cancel()
        await connection.close()
        finishTimer?.cancel()
        events?.cancel()
        continuation?.finish(throwing: error)
        continuation = nil
    }
}

private func googleTranslationSilenceMilliseconds(_ audio: Data) -> Double? {
    guard audio.count >= 2 else { return nil }
    return audio.withUnsafeBytes { bytes in
        let sampleCount = bytes.count / 2
        for index in 0..<sampleCount {
            let sample = Int16(bitPattern: UInt16(bytes[2 * index]) | UInt16(bytes[2 * index + 1]) << 8)
            if abs(Int(sample)) > 128 { return nil }
        }
        return Double(sampleCount) / 24
    }
}
