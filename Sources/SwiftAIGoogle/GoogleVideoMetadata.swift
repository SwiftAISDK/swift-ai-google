import Foundation
import SwiftAIProvider

/// Preprocessing controls for a video file part in a Gemini prompt.
/// Place `jsonValue` under the part's `providerMetadata["google"]["videoMetadata"]`.
public struct GoogleVideoMetadata: Codable, Equatable, Sendable {
    public enum ContentLayer: String, Codable, Sendable {
        case frames = "FRAMES"
        case audio = "AUDIO"
        case transcript = "TRANSCRIPT"
    }

    public var startOffset: String?
    public var endOffset: String?
    /// Frames per second in (0, 24]. The service defaults to 1 when omitted.
    public var fps: Double?
    public var contentLayers: [ContentLayer]?

    public init(startOffset: String? = nil, endOffset: String? = nil, fps: Double? = nil) {
        self.startOffset = startOffset
        self.endOffset = endOffset
        self.fps = fps
    }

    public init(
        startOffset: String? = nil,
        endOffset: String? = nil,
        fps: Double? = nil,
        contentLayers: [ContentLayer]
    ) {
        self.init(startOffset: startOffset, endOffset: endOffset, fps: fps)
        self.contentLayers = contentLayers
    }

    public var jsonValue: JSONValue {
        var value: [String: JSONValue] = [:]
        value["startOffset"] = startOffset.map(JSONValue.string)
        value["endOffset"] = endOffset.map(JSONValue.string)
        value["fps"] = fps.map(JSONValue.number)
        value["contentLayers"] = contentLayers.map { .array($0.map(\.rawValue)) }
        return .object(value)
    }
}

func googleVideoMetadata(_ metadata: [String: JSONValue], providerOptionsNames: [String]) throws -> JSONValue? {
    try googleFilePartFields(metadata, providerOptionsNames: providerOptionsNames)["videoMetadata"]
}
