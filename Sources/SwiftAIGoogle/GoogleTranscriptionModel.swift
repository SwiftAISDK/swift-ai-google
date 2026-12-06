import Foundation
import SwiftAIProvider
import SwiftAITransport

/// Gemini unary transcription through Interactions and streaming through Live.
public struct GoogleTranscriptionModel: TranscriptionModel, StreamingTranscriptionModel {
    public var providerID: String { config.providerID }
    public let modelID: String
    private let config: GoogleModelConfiguration
    private let finishGraceMilliseconds: Int

    init(modelID: String, config: GoogleModelConfiguration, finishGraceMilliseconds: Int = 3_000) {
        self.modelID = modelID
        self.config = config
        self.finishGraceMilliseconds = finishGraceMilliseconds
    }

    public func transcribe(_ request: AudioTranscriptionRequest) async throws -> TranscriptionResult {
        guard !modelID.contains("-live") else {
            throw AIError.invalidArgument(argument: "modelID",
                                          message: "Model '\(modelID)' only supports streaming transcription. Use streamTranscription, or a unary model such as 'gemini-3.5-transcribe'.")
        }
        let timestamp = Date()
        let options = try googleGeminiTranscriptionOptions(request.providerOptions, namespaces: ["google"])
        var transcription: [String: JSONValue] = [:]
        transcription["language_codes"] = options["languageCodes"]
        transcription["custom_vocabulary"] = options["customVocabulary"]
        let diarization = options["diarization"] == true
        let wordTiming = options["wordTimestamp"]?.boolValue ?? (request.timestampGranularities?.contains(.word) == true)
        if options["mode"] != nil || diarization || wordTiming {
            var mode: [String: JSONValue] = ["type": .string((options["mode"]?.stringValue ?? "VERBATIM").lowercased())]
            if diarization { mode["diarization_mode"] = "speaker" }
            if wordTiming { mode["timestamp_granularities"] = ["word"] }
            transcription["mode"] = .object(mode)
        }
        var body: [String: JSONValue] = [
            "model": .string(modelID),
            "input": [["type": "audio", "data": .string(request.audio.base64EncodedString()), "mime_type": .string(request.mimeType)]]
        ]
        if !transcription.isEmpty { body["generation_config"] = ["transcription_config": .object(transcription)] }
        let response = try await config.sendJSONResponse(path: "/interactions", modelID: modelID, body: .object(body),
                                                         headers: request.headers, abortSignal: request.abortSignal)
        let raw = response.json
        guard raw.objectValue != nil,
              raw["steps"] == nil || raw["steps"] == .null || raw["steps"]?.arrayValue != nil,
              raw["usage"] == nil || raw["usage"] == .null || raw["usage"]?.objectValue != nil else {
            throw AIError.invalidResponse(provider: providerID, message: "Invalid Google Interactions transcription response.")
        }
        var text = ""
        var segments: [TranscriptionSegment] = []
        for step in raw["steps"]?.arrayValue ?? [] {
            for content in step["content"]?.arrayValue ?? [] where content["type"] == "text" {
                guard let fragment = content["text"]?.stringValue else { continue }
                text += fragment
                for word in content["annotations"]?.arrayValue ?? [] where word["type"] == "word_info" {
                    guard let wordText = word["text"]?.stringValue,
                          let start = googleTranscriptionOffset(word["start_offset"]?.stringValue),
                          let end = googleTranscriptionOffset(word["end_offset"]?.stringValue) else { continue }
                    segments.append(TranscriptionSegment(text: wordText, startSecond: start, endSecond: end))
                }
            }
        }
        let usage = raw["usage"]?.objectValue
        return TranscriptionResult(
            text: text, rawValue: raw, segments: segments,
            providerMetadata: usage.map { ["google": ["usage": .object($0)]] } ?? [:],
            requestMetadata: .init(body: .object(body), headers: request.headers, url: try config.url(modelID, "/interactions").absoluteString),
            responseMetadata: .init(timestamp: timestamp, modelID: modelID, headers: response.response.headers, body: raw),
            usage: usage, words: segments.isEmpty ? nil : segments
        )
    }

    public func stream(_ request: StreamingTranscriptionRequest) async throws -> StreamingTranscriptionResult {
        do {
            try request.abortSignal?.throwIfAborted()
            guard modelID.contains("-live") else {
                throw AIError.invalidArgument(argument: "modelID", message: "Model '\(modelID)' does not support streaming transcription. Use a live model such as 'gemini-3.5-transcribe-live'.")
            }
            let timestamp = Date()
            var options = try googleGeminiTranscriptionOptions(request.providerOptions, namespaces: ["google"])
            guard request.inputAudioFormat.mediaType == "audio/pcm",
                  request.inputAudioFormat.sampleRate == nil || request.inputAudioFormat.sampleRate == 16_000 else {
                throw AIError.invalidArgument(argument: "inputAudioFormat", message: "The Gemini Live transcription API only supports 16kHz 16-bit PCM input audio.")
            }
            let manualActivity = options.removeValue(forKey: "streaming")?["automaticActivityDetection"]?["disabled"] == true
            var setup: [String: JSONValue] = [
                "model": .string(modelID.contains("/") ? modelID : "models/\(modelID)"),
                "inputAudioTranscription": .object(options)
            ]
            if manualActivity { setup["realtimeInputConfig"] = ["automaticActivityDetection": ["disabled": true]] }
            let connection = try await googleLiveAPIConnection(
                config: config, headers: request.headers, feature: "transcription", abortSignal: request.abortSignal
            )
            return googleLiveTranscriptionResult(
                connection: connection, request: request, setup: .object(setup),
                providerID: providerID, serviceName: "Google Live", manualActivityDetection: manualActivity,
                finishGraceMilliseconds: finishGraceMilliseconds, timestamp: timestamp, modelID: modelID
            )
        } catch {
            request.audio.cancelFromConsumer()
            throw error
        }
    }
}
