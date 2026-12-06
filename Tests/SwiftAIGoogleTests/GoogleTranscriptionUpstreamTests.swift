import Foundation
import Testing
import SwiftAIProvider
import SwiftAITransport
@testable import SwiftAIGoogle

// @ai-sdk/google, transcription/google-transcription-model.test.ts.
@Suite struct GoogleTranscriptionUpstreamTests {
    @Test func unaryTranscriptionUsesInteractionsAndCorrectOptions() async throws {
        let transport = RecordingTransport(responses: Array(repeating: jsonResponse(
            #"{"id":"interactions/test","status":"completed","steps":[{"type":"model_output","content":[{"type":"text","text":"Hello world."}]}],"usage":{"total_tokens":10,"total_input_tokens":10,"total_output_tokens":0}}"#
        ), count: 3))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "test-api-key", transport: transport))
        let model = try provider.transcriptionModel("gemini-3.5-transcribe")
        let data = Data([1, 2, 3, 4])
        let output = try await model.transcribe(.init(audio: data, mimeType: "audio/wav", providerOptions: [
            "google": ["customVocabulary": ["Gemini", "Kubernetes"], "languageCodes": ["es-ES"], "mode": "SMART"]
        ]))
        _ = try await model.transcribe(.init(audio: data, mimeType: "audio/wav", providerOptions: [
            "google": ["diarization": true, "wordTimestamp": true]
        ]))
        _ = try await model.transcribe(.init(audio: data, mimeType: "audio/wav"))
        let requests = await transport.requests()
        #expect(requests[0].url.absoluteString == "https://generativelanguage.googleapis.com/v1beta/interactions")
        #expect(requests[0].headers["x-goog-api-key"] == "test-api-key")
        let bodies = try requests.map { try decodeJSONBody(try #require($0.body)) }
        #expect(bodies[0] == [
            "model": "gemini-3.5-transcribe", "input": [["type": "audio", "data": "AQIDBA==", "mime_type": "audio/wav"]],
            "generation_config": ["transcription_config": [
                "language_codes": ["es-ES"], "custom_vocabulary": ["Gemini", "Kubernetes"], "mode": ["type": "smart"]
            ]]
        ])
        #expect(bodies[1]["generation_config"]?["transcription_config"] == [
            "mode": ["type": "verbatim", "diarization_mode": "speaker", "timestamp_granularities": ["word"]]
        ])
        #expect(bodies[2]["generation_config"] == nil)
        #expect(output.text == "Hello world.")
        #expect(output.usage == ["total_tokens": 10, "total_input_tokens": 10, "total_output_tokens": 0])
        #expect(output.providerMetadata == ["google": ["usage": .object(output.usage ?? [:])]])
    }

    @Test func convertsPublishedWordAnnotationsToSeconds() async throws {
        let transport = RecordingTransport(response: jsonResponse(
            #"{"id":"interactions/test","status":"completed","steps":[{"type":"model_output","content":[{"type":"text","text":"The quick brown fox.","annotations":[{"type":"word_info","text":"The","speaker":"spk:0","start_offset":"0.100s","end_offset":"0.100s"},{"type":"word_info","text":"quick","speaker":"spk:0","start_offset":"0.100s","end_offset":"0.400s"},{"type":"word_info","text":"brown","speaker":"spk:0","start_offset":"0.400s","end_offset":"0.700s"},{"type":"word_info","text":"fox.","speaker":"spk:0","start_offset":"0.700s","end_offset":"1s"}]}]}],"usage":{"total_input_tokens":64}}"#
        ))
        let provider = try GoogleGenerativeAIProvider(configuration: .init(apiKey: "test-api-key", transport: transport))
        let result = try await provider.transcriptionModel("gemini-3.5-transcribe").transcribe(
            .init(audio: Data([1, 2, 3, 4]), mimeType: "audio/wav")
        )
        #expect(result.text == "The quick brown fox.")
        #expect(result.segments == [
            .init(text: "The", startSecond: 0.1, endSecond: 0.1),
            .init(text: "quick", startSecond: 0.1, endSecond: 0.4),
            .init(text: "brown", startSecond: 0.4, endSecond: 0.7),
            .init(text: "fox.", startSecond: 0.7, endSecond: 1)
        ])
    }

    @Test(arguments: ["IDLE", "REQUIRES_ACTION"])
    func liveTranscriptionWaitsForSetupAndFinalizesPartialText(_ status: String) async throws {
        let socket = WeeklyRealtimeFixture()
        var settings = GoogleProviderSettings(apiKey: "test-api-key")
        settings.webSocketTransport = socket
        let provider = try GoogleGenerativeAIProvider(configuration: settings)
        let model = provider.streamingTranscriptionModel("gemini-3.5-transcribe-live")
        let result = try await model.stream(.init(
            audio: .chunks([Data([1, 2, 3])]), inputAudioFormat: .init(mediaType: "audio/pcm", sampleRate: 16_000),
            providerOptions: ["google": ["customVocabulary": ["Gemini"], "languageCodes": ["en-US"]]]
        ))
        defer { result.cancel() }
        let handshake = try #require(socket.requests().first)
        #expect(handshake.url.absoluteString == "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=test-api-key")
        #expect(handshake.headers["x-goog-api-key"] == nil)
        socket.connection.open()
        try await socket.connection.waitForMessages(1)
        #expect(socket.connection.messages() == [["setup": [
            "model": "models/gemini-3.5-transcribe-live",
            "inputAudioTranscription": ["languageCodes": ["en-US"], "customVocabulary": ["Gemini"]]
        ]]])
        socket.connection.json(["setupComplete": [:]])
        try await socket.connection.waitForMessages(3)
        #expect(Array(socket.connection.messages().dropFirst()) == [
            ["realtimeInput": ["audio": ["data": "AQID", "mimeType": "audio/pcm;rate=16000"]]],
            ["realtimeInput": ["audioStreamEnd": true]]
        ])
        socket.connection.json(["serverContent": ["interimInputTranscription": ["text": "hel"]]])
        socket.connection.json(["serverContent": ["inputTranscription": ["text": "hello ", "languageCode": "en-US"]]])
        socket.connection.json(["serverContent": ["inputTranscription": ["text": "world.", "finished": true]]])
        socket.connection.json(["usageMetadata": ["promptTokenCount": 7], "serverContent": ["turnComplete": true, "interactionStatus": .string(status)]])
        var parts: [StreamingTranscriptionPart] = []
        for try await part in result.stream { parts.append(part) }
        #expect(parts == [
            .streamStart(warnings: []),
            .transcriptPartial(id: "google-segment-0", text: "hel"),
            .transcriptDelta(id: "google-segment-0", delta: "hello "),
            .transcriptDelta(id: "google-segment-0", delta: "world."),
            .transcriptFinal(id: "google-segment-0", text: "hello world."),
            .finish(.init(text: "hello world.", language: "en-US",
                          providerMetadata: ["google": ["usageMetadata": ["promptTokenCount": 7]]],
                          usage: ["promptTokenCount": 7]))
        ])
    }

    @Test func finalizesLatestInterimTextWhenSocketEndsAfterInput() async throws {
        let socket = WeeklyRealtimeFixture()
        var settings = GoogleProviderSettings(apiKey: "test-api-key")
        settings.webSocketTransport = socket
        let provider = try GoogleGenerativeAIProvider(configuration: settings)
        let model = provider.streamingTranscriptionModel("gemini-3.5-transcribe-live")
        let result = try await model.stream(.init(
            audio: .chunks([Data([1, 2, 3])]), inputAudioFormat: .init(mediaType: "audio/pcm", sampleRate: 16_000),
            providerOptions: ["google": ["mode": "SMART"]], includeRawChunks: true
        ))
        defer { result.cancel() }
        socket.connection.open()
        socket.connection.json(["setupComplete": [:]])
        try await socket.connection.waitForMessages(3)
        #expect(socket.connection.messages()[0]["setup"]?["inputAudioTranscription"] == ["mode": "SMART"])
        socket.connection.json(["serverContent": ["interimInputTranscription": ["text": "hel"]]])
        let revision: JSONValue = ["serverContent": ["interimInputTranscription": ["text": "hello world."]]]
        socket.connection.json(revision)
        socket.connection.serverClose(1000)
        var parts: [StreamingTranscriptionPart] = []
        for try await part in result.stream { parts.append(part) }
        #expect(parts.contains(.raw(revision)))
        #expect(parts.contains(.transcriptPartial(id: "google-segment-0", text: "hel")))
        #expect(parts.dropLast().last == .transcriptFinal(id: "google-segment-0", text: "hello world."))
        #expect(parts.last == .finish(.init(text: "hello world.")))
    }

    @Test func rejectsCrossedTranscriptionRoutesAndUnsupportedLiveAudioBeforeConnecting() async throws {
        let socket = WeeklyRealtimeFixture()
        var settings = GoogleProviderSettings(apiKey: "test-api-key")
        settings.webSocketTransport = socket
        let provider = try GoogleGenerativeAIProvider(configuration: settings)
        let liveID = "gemini-3.5-transcribe-live"
        let fileID = "gemini-3.5-transcribe"
        let fileRequest = AudioTranscriptionRequest(audio: Data([1]), mimeType: "audio/wav")
        await #expect(throws: AIError.self) { try await provider.transcriptionModel(liveID).transcribe(fileRequest) }
        await #expect(throws: AIError.self) {
            try await provider.streamingTranscriptionModel(fileID).stream(.init(
                audio: .chunks([Data([1])]), inputAudioFormat: .init(mediaType: "audio/pcm", sampleRate: 16_000)
            ))
        }
        for format: AIStreamingAudioFormat in [.init(mediaType: "audio/pcm", sampleRate: 24_000), .init(mediaType: "audio/wav")] {
            await #expect(throws: AIError.self) {
                try await provider.streamingTranscriptionModel(liveID).stream(.init(audio: .chunks([Data([1])]), inputAudioFormat: format))
            }
        }
        #expect(socket.requests().isEmpty)
    }
}
