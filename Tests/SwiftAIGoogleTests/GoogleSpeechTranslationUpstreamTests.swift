import Foundation
import Testing
import SwiftAIProvider
import SwiftAIProviderUtilities
import SwiftAITransport
@testable import SwiftAIGoogle

// google-speech-translation-model.test.ts and its recorded WebSocket fixture.
@Suite struct GoogleSpeechTranslationUpstreamTests {
    private let modelID = "gemini-3.5-live-translate-preview"
    private var request: SpeechTranslationRequest {
        .init(audio: .chunks([Data([1, 2, 3])]), inputAudioFormat: .init(mediaType: "audio/pcm", sampleRate: 16_000), targetLanguage: "es")
    }

    @Test func gatesInputUntilSetupAndReportsBillableAudioUsage() async throws {
        let transport = WeeklyRealtimeFixture()
        var request = self.request
        request.headers = ["X-GOOG-API-KEY": "per-call", "X-Test": "custom"]
        request.providerOptions = ["google": ["echoTargetLanguage": true]]
        let model = try provider(transport).speechTranslation(modelID)
        #expect(model.providerID == "google.speech-translation")
        let result = try await model.stream(request)
        defer { result.cancel() }
        let socket = transport.connection
        let handshake = try #require(transport.requests().first)
        #expect(handshake.url.absoluteString == "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=per-call")
        #expect(handshake.headers["x-goog-api-key"] == nil)
        #expect(handshake.headers["x-test"] == "custom")
        socket.open()
        try await socket.waitForMessages(1)
        let setup: JSONValue = [
            "model": "models/gemini-3.5-live-translate-preview", "generationConfig": [
                "responseModalities": ["AUDIO"],
                "translationConfig": ["targetLanguageCode": "es", "echoTargetLanguage": true]
            ], "inputAudioTranscription": [:], "outputAudioTranscription": [:]
        ]
        #expect(socket.messages() == [["setup": setup]])
        #expect(result.requestMetadata.body == setup)
        #expect(result.responseMetadata.modelID == modelID)
        socket.json(["setupComplete": [:]])
        try await socket.waitForMessages(3)
        #expect(socket.messages() == [
            ["setup": setup],
            ["realtimeInput": ["audio": ["data": "AQID", "mimeType": "audio/pcm;rate=16000"]]],
            ["realtimeInput": ["audioStreamEnd": true]]
        ])
        socket.json(["serverContent": ["inputTranscription": ["text": "Hello"]]])
        socket.json(["serverContent": [
            "modelTurn": ["parts": [["inlineData": ["data": "BAUG"]]]],
            "outputTranscription": ["text": "Hola"]
        ]])
        socket.json(["usageMetadata": [
            "promptTokensDetails": [["modality": "AUDIO", "tokenCount": 10], ["modality": "TEXT", "tokenCount": 2]],
            "responseTokensDetails": [["modality": "AUDIO", "tokenCount": 20], ["modality": "TEXT", "tokenCount": 3]]
        ]])
        socket.json(["serverContent": ["turnComplete": true]])
        let parts = try await collect(result)
        try #require(parts.count == 7)
        guard case .streamStart([]) = parts[0],
              case .sourceTranscriptDelta("google-item-0", "Hello", _) = parts[1],
              case let .audio("google-item-0", data, _, _) = parts[2],
              case .outputTextDelta("google-item-0", "Hola", _) = parts[3],
              case .sourceTranscriptFinal("google-item-0", "Hello", _, _, _, _) = parts[4],
              case .outputTextFinal("google-item-0", "Hola", _) = parts[5],
              case let .finish(finish) = parts[6] else { Issue.record("Unexpected translation events"); return }
        #expect(data == Data([4, 5, 6]))
        #expect(finish == .init(sourceText: "Hello", outputText: "Hola", usage: ["inputAudioTokens": 10, "outputAudioTokens": 20]))
    }

    @Test func replaysPublishedLiveTranslationFixture() async throws {
        let transport = WeeklyRealtimeFixture()
        let baseURL = "https://generativelanguage.googleapis.com/v1beta"
        var config = GoogleModelConfiguration(
            http: .init(providerID: "google.generative-ai", headers: ["x-goog-api-key": "test-api-key"],
                        transport: URLSessionTransport.shared, url: { _, path in try requireURL(baseURL + path) }),
            baseURL: baseURL
        )
        config.webSocketTransport = transport
        let model = GoogleSpeechTranslationModel(modelID: modelID, config: config, finishGraceMilliseconds: 0)
        let result = try await model.stream(request)
        defer { result.cancel() }
        let socket = transport.connection
        let url = try #require(Bundle.module.url(forResource: "google-live-speech-translation.chunks", withExtension: "txt"))
        let frames = try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map { try decodeJSONBody(Data($0.utf8)) }
        socket.open()
        socket.json(try #require(frames.first))
        try await socket.waitForMessages(3)
        for frame in frames.dropFirst() { socket.json(frame) }
        let parts = try await collect(result)
        let audio: [Data] = parts.compactMap {
            if case let .audio("google-item-0", audio, _, _) = $0 { return audio }
            return nil
        }
        #expect(audio.map { $0.base64EncodedString() } == ["AQIDBAUGBwg=", "AAAAAAAAAAAAAAAA"])
        guard case let .finish(finish) = parts.last else { Issue.record("Missing finish"); return }
        #expect(finish.sourceText == "The quick brown fox jumps over the lazy dog.")
        #expect(finish.outputText == "El zorro marrón rápido salta sobre el perro perezoso.")
        #expect(finish.usage == ["inputAudioTokens": 150, "outputAudioTokens": 150])
    }

    @Test func continuousTranslationFinishesAfterTrailingOutputSilence() async throws {
        let transport = WeeklyRealtimeFixture()
        var input = request
        input.includeRawChunks = true
        let result = try await provider(transport).speechTranslation(modelID).stream(input)
        defer { result.cancel() }
        let socket = transport.connection
        socket.open()
        socket.json(["setupComplete": [:]])
        try await socket.waitForMessages(3)
        let transcript: JSONValue = ["serverContent": [
            "inputTranscription": ["text": "Hello"], "outputTranscription": ["text": "Hola"]
        ]]
        socket.json(transcript)
        let silence = Data(repeating: 0, count: 48_000).base64EncodedString()
        socket.json(["serverContent": ["modelTurn": ["parts": [["inlineData": ["data": .string(silence)]]]]]])
        let parts = try await collect(result)
        #expect(parts.contains { if case let .raw(value) = $0 { return value == transcript }; return false })
        guard case let .finish(finish) = parts.last else { Issue.record("Missing finish"); return }
        #expect(finish == .init(sourceText: "Hello", outputText: "Hola"))
        #expect(socket.closes() == [1000])
    }

    @Test func surfacesServerErrorAndUnexpectedSocketClose() async throws {
        let transport = WeeklyRealtimeFixture()
        let result = try await provider(transport).speechTranslation(modelID).stream(request)
        transport.connection.open()
        transport.connection.serverClose(1006, reason: "network lost")
        do { _ = try await collect(result); Issue.record("Expected early close to fail") }
        catch let error as AISpeechTranslationStreamError {
            #expect(error.closeMetadata == .init(code: 1006, reason: "network lost"))
        }
        let next = WeeklyRealtimeFixture()
        let rejected = try await provider(next).speechTranslation(modelID).stream(request)
        next.connection.open()
        next.connection.json(["error": ["message": "bad request"]])
        do { _ = try await collect(rejected); Issue.record("Expected server error to fail") }
        catch let error as AISpeechTranslationStreamError { #expect(error.message == "bad request") }
    }

    @Test func validatesAudioAndEchoSettingBeforeConnecting() async throws {
        let transport = WeeklyRealtimeFixture()
        let model = try provider(transport).speechTranslation(modelID)
        for format: AIStreamingAudioFormat in [.init(mediaType: "audio/wav"), .init(mediaType: "audio/pcm", sampleRate: 24_000)] {
            var request = self.request
            request.inputAudioFormat = format
            let observed = request
            await #expect(throws: AIError.self) { try await model.stream(observed) }
        }
        #expect(transport.requests().isEmpty)
    }

    @Test func drainsTwoTurnsAfterInputAndFinishesWhenTheSocketClosesDuringGrace() async throws {
        let transport = WeeklyRealtimeFixture()
        let result = try await provider(transport).speechTranslation(modelID).stream(request)
        defer { result.cancel() }
        let socket = transport.connection
        socket.open()
        socket.json(["setupComplete": [:]])
        try await socket.waitForMessages(3)
        socket.json(["serverContent": [
            "inputTranscription": ["text": "Hello"], "outputTranscription": ["text": "Hola"], "turnComplete": true
        ]])
        socket.json(["serverContent": [
            "inputTranscription": ["text": " world"], "outputTranscription": ["text": " mundo"], "turnComplete": true
        ]])
        socket.serverClose(1000)
        let parts = try await collect(result)
        let output: [String] = parts.compactMap {
            if case let .outputTextFinal(id, text, _) = $0 { return "\(id ?? ""):\(text)" }
            return nil
        }
        #expect(output == ["google-item-0:Hola", "google-item-1: mundo"])
        guard case let .finish(finish) = parts.last else { Issue.record("Missing finish"); return }
        #expect(finish == .init(sourceText: "Hello world", outputText: "Hola mundo"))
    }

    @Test func logsIgnoredInputLanguageAndOutputFormatAndCancelsBeforeSetup() async throws {
        let transport = WeeklyRealtimeFixture()
        let pipe = AIStreamingAudioInput.makeStream()
        var request = self.request
        request.audio = pipe.input
        request.sourceLanguage = "en"
        request.outputAudioFormat = .init(mediaType: "audio/wav")
        let result = try await provider(transport).speechTranslation(modelID).stream(request)
        transport.connection.open()
        var iterator = result.stream.makeAsyncIterator()
        guard case let .streamStart(warnings) = try await iterator.next() else {
            Issue.record("Missing stream start"); return
        }
        #expect(warnings == [
            AIWarning(type: "unsupported", feature: "sourceLanguage",
                      message: "The Gemini Live translation API auto-detects the source language and does not accept a source language."),
            AIWarning(type: "unsupported", feature: "outputAudioFormat",
                      message: "The Gemini Live API always outputs 24kHz 16-bit PCM audio and does not accept an output audio format.")
        ])
        try await transport.connection.waitForMessages(1)
        result.cancel()
        #expect(try await iterator.next() == nil)
        #expect(transport.connection.closes() == [1000])
        #expect(transport.connection.messages().count == 1)
        #expect(pipe.writer.send(Data([1, 2])) == .terminated)
    }

    @Test func missingAPIKeyFailsBeforeOpeningTheSocket() async throws {
        let transport = WeeklyRealtimeFixture()
        let baseURL = "https://generativelanguage.googleapis.com/v1beta"
        var config = GoogleModelConfiguration(
            http: .init(providerID: "google.generative-ai", headers: [:], transport: URLSessionTransport.shared,
                        url: { _, path in try requireURL(baseURL + path) }),
            baseURL: baseURL
        )
        config.webSocketTransport = transport
        let model = GoogleSpeechTranslationModel(modelID: modelID, config: config)
        let audio = AIStreamingAudioInput.makeStream()
        var request = self.request
        request.audio = audio.input
        let observed = request
        await #expect(throws: AIError.invalidArgument(
            argument: "apiKey", message: "Google Generative AI API key is required for streaming translation."
        )) { try await model.stream(observed) }
        #expect(transport.requests().isEmpty)
        #expect(audio.writer.send(Data([1, 2])) == .terminated)
    }

    @Test func cancelsInputOnTransportSetupErrorAndOnExternalAbort() async throws {
        var settings = GoogleProviderSettings(apiKey: "test-api-key")
        settings.webSocketTransport = FailingGoogleTranslationTransport()
        let failing = try GoogleGenerativeAIProvider(configuration: settings).speechTranslation(modelID)
        let rejected = AIStreamingAudioInput.makeStream()
        var failedRequest = request
        failedRequest.audio = rejected.input
        let observed = failedRequest
        await #expect(throws: GoogleTranslationFixtureError.setup) { try await failing.stream(observed) }
        #expect(rejected.writer.send(Data([1, 2])) == .terminated)

        let controller = AIAbortController()
        let transport = WeeklyRealtimeFixture()
        let audio = AIStreamingAudioInput.makeStream()
        var pending = request
        pending.audio = audio.input
        pending.abortSignal = controller.signal
        let result = try await provider(transport).speechTranslation(modelID).stream(pending)
        transport.connection.open()
        try await transport.connection.waitForMessages(1)
        transport.connection.json(["setupComplete": [:]])
        audio.writer.send(Data([1, 2, 3]))
        try await transport.connection.waitForMessages(2)
        controller.abort(reason: "translation aborted")
        await #expect(throws: AIAbortError.self) { try await collect(result) }
        #expect(transport.connection.closes() == [1000])
        #expect(audio.writer.send(Data([1, 2])) == .terminated)
    }

    @Test func completesAfterTheAudioEndsWhenTheLastTurnFinishedEarlier() async throws {
        let transport = WeeklyRealtimeFixture()
        let audio = AIStreamingAudioInput.makeStream()
        let model = try provider(transport).speechTranslation(modelID)
        var pending = request
        pending.audio = audio.input
        let result = try await model.stream(pending)
        defer { result.cancel() }
        transport.connection.open()
        try await transport.connection.waitForMessages(1)
        transport.connection.json(["setupComplete": [:]])
        audio.writer.send(Data([1, 2, 3]))
        try await transport.connection.waitForMessages(2)
        transport.connection.json(["serverContent": [
            "inputTranscription": ["text": "Hello"], "outputTranscription": ["text": "Hola"]
        ]])
        transport.connection.json(["serverContent": ["turnComplete": true]])
        var iterator = result.stream.makeAsyncIterator()
        var translated: String?
        while let event = try await iterator.next() {
            if case let .outputTextFinal(_, text, _) = event {
                translated = text
                break
            }
        }
        #expect(translated == "Hola")
        #expect(transport.connection.closes().isEmpty)
        audio.writer.finish()
        try await transport.connection.waitForMessages(3)
        guard case let .finish(finish) = try await iterator.next() else { Issue.record("Missing finish"); return }
        #expect(finish == .init(sourceText: "Hello", outputText: "Hola"))
        transport.connection.json(["serverContent": ["outputTranscription": ["text": "ignored"]]])
        #expect(try await iterator.next() == nil)
        #expect(transport.connection.closes() == [1000])
    }

    @Test func forwardsEveryRawProviderChunk() async throws {
        let transport = WeeklyRealtimeFixture()
        var request = self.request
        request.includeRawChunks = true
        let result = try await provider(transport).speechTranslation(modelID).stream(request)
        defer { result.cancel() }
        let events: [JSONValue] = [
            ["setupComplete": [:]],
            ["serverContent": ["outputTranscription": ["text": "Hola"]]],
            ["serverContent": ["turnComplete": true]]
        ]
        transport.connection.open()
        transport.connection.json(events[0])
        try await transport.connection.waitForMessages(3)
        for event in events.dropFirst() { transport.connection.json(event) }
        let parts = try await collect(result)
        let raw = parts.compactMap { part -> JSONValue? in
            if case let .raw(value) = part { return value }
            return nil
        }
        #expect(raw == events)
    }

    @Test func deprecatedFactorySelectsTheSameProviderAndModel() throws {
        let google = try provider(WeeklyRealtimeFixture())
        let model = google.translation(modelID)
        #expect(model.providerID == "google.speech-translation")
        #expect(model.modelID == "gemini-3.5-live-translate-preview")
    }

    private func provider(_ transport: WeeklyRealtimeFixture) throws -> GoogleGenerativeAIProvider {
        var settings = GoogleProviderSettings(apiKey: "test-api-key")
        settings.webSocketTransport = transport
        return try GoogleGenerativeAIProvider(configuration: settings)
    }

    private func collect(_ result: SpeechTranslationModelResult) async throws -> [SpeechTranslationPart] {
        var parts: [SpeechTranslationPart] = []
        for try await part in result.stream { parts.append(part) }
        return parts
    }
}

private enum GoogleTranslationFixtureError: Error {
    case setup
}

private struct FailingGoogleTranslationTransport: AIDuplexWebSocketTransport {
    func connect(_ request: AIDuplexWebSocketRequest) async throws -> any AIDuplexWebSocketConnection {
        throw GoogleTranslationFixtureError.setup
    }
}
