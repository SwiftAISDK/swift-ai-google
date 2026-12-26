import Foundation
import SwiftAIProvider

/// File inspection options for Gemini GenerateContent. Set the file part's
/// provider metadata to `["google": options.jsonValue]` (or `"googleVertex"`
/// for Vertex AI).
public struct GoogleFilePartOptions: Equatable, Sendable {
    public enum MediaResolution: String, Sendable {
        case low = "MEDIA_RESOLUTION_LOW"
        case medium = "MEDIA_RESOLUTION_MEDIUM"
        case high = "MEDIA_RESOLUTION_HIGH"
    }

    /// Select how Gemini processes a video file in GenerateContent.
    public enum MediaProcessing: String, Sendable {
        case auto = "AUTO"
        case agentic = "AGENTIC"
        case `static` = "STATIC"
    }

    public struct DocumentMetadata: Equatable, Sendable {
        public enum ContentLayer: String, Sendable {
            case pageImage = "PAGE_IMAGE"
            case pageText = "PAGE_TEXT"
        }

        public var startPage: Int?
        public var endPage: Int?
        public var contentLayers: [ContentLayer]?

        /// Page numbers are one-based and inclusive.
        public init(startPage: Int? = nil, endPage: Int? = nil, contentLayers: [ContentLayer]? = nil) {
            self.startPage = startPage
            self.endPage = endPage
            self.contentLayers = contentLayers
        }

        var jsonValue: JSONValue {
            .object([
                "startPage": startPage.map { .number(Double($0)) },
                "endPage": endPage.map { .number(Double($0)) },
                "contentLayers": contentLayers.map { .array($0.map(\.rawValue)) }
            ])
        }
    }

    public struct SpreadsheetMetadata: Equatable, Sendable {
        public enum ContentLayer: String, Sendable {
            case data = "DATA"
            case formulas = "FORMULAS"
            case visual = "VISUAL"
        }

        public var sheetIndex: Int?
        public var visibleCells: String?
        public var contentLayers: [ContentLayer]?

        /// Select a one-based sheet and an optional A1 cell or range.
        public init(sheetIndex: Int? = nil, visibleCells: String? = nil, contentLayers: [ContentLayer]? = nil) {
            self.sheetIndex = sheetIndex
            self.visibleCells = visibleCells
            self.contentLayers = contentLayers
        }

        var jsonValue: JSONValue {
            .object([
                "sheetIndex": sheetIndex.map { .number(Double($0)) },
                "visibleCells": visibleCells.map(JSONValue.string),
                "contentLayers": contentLayers.map { .array($0.map(\.rawValue)) }
            ])
        }
    }

    public struct AudioMetadata: Equatable, Sendable {
        public var startOffset: String?
        public var endOffset: String?

        /// Pass offsets as duration strings in seconds, for example `"30.5s"`.
        public init(startOffset: String? = nil, endOffset: String? = nil) {
            self.startOffset = startOffset
            self.endOffset = endOffset
        }

        var jsonValue: JSONValue {
            .object([
                "startOffset": startOffset.map(JSONValue.string),
                "endOffset": endOffset.map(JSONValue.string)
            ])
        }
    }

    public enum ImageReferenceType: String, Sendable {
        case baseImage = "BASE_IMAGE"
        case mask = "MASK"
    }

    public var imageReferenceType: ImageReferenceType?
    public var mediaResolution: MediaResolution?
    /// MIME type for a remote file supplied through AIContentPart.imageURL.
    public var mimeType: String?
    public var mediaProcessing: MediaProcessing?
    public var documentMetadata: DocumentMetadata?
    public var spreadsheetMetadata: SpreadsheetMetadata?
    public var audioMetadata: AudioMetadata?
    public var videoMetadata: GoogleVideoMetadata?

    public init(
        mediaResolution: MediaResolution? = nil,
        mediaProcessing: MediaProcessing? = nil,
        mimeType: String? = nil,
        documentMetadata: DocumentMetadata? = nil,
        spreadsheetMetadata: SpreadsheetMetadata? = nil,
        audioMetadata: AudioMetadata? = nil,
        videoMetadata: GoogleVideoMetadata? = nil,
        imageReferenceType: ImageReferenceType? = nil
    ) {
        self.imageReferenceType = imageReferenceType
        self.mediaResolution = mediaResolution
        self.mediaProcessing = mediaProcessing
        self.mimeType = mimeType
        self.documentMetadata = documentMetadata
        self.spreadsheetMetadata = spreadsheetMetadata
        self.audioMetadata = audioMetadata
        self.videoMetadata = videoMetadata
    }

    public var jsonValue: JSONValue {
        .object([
            "imageMetadata": imageReferenceType.map { .object(["referenceType": .string($0.rawValue)]) },
            "mediaResolution": mediaResolution.map { .object(["level": .string($0.rawValue)]) },
            "mimeType": mimeType.map(JSONValue.string),
            "mediaProcessing": mediaProcessing.map { .string($0.rawValue) },
            "documentMetadata": documentMetadata?.jsonValue,
            "spreadsheetMetadata": spreadsheetMetadata?.jsonValue,
            "audioMetadata": audioMetadata?.jsonValue,
            "videoMetadata": videoMetadata?.jsonValue
        ])
    }
}

func googleFilePartFields(
    _ metadata: [String: JSONValue],
    providerOptionsNames: [String]
) throws -> [String: JSONValue] {
    guard let options = googlePartProviderOptions(metadata, providerOptionsNames: providerOptionsNames) else {
        return [:]
    }
    let specs: [(String, [GoogleInspectionField])] = [
        ("imageMetadata", [("referenceType", googleStringIn(["BASE_IMAGE", "MASK"]))]),
        ("mediaResolution", [("level", googleStringIn(["MEDIA_RESOLUTION_LOW", "MEDIA_RESOLUTION_MEDIUM", "MEDIA_RESOLUTION_HIGH"]))]),
        ("documentMetadata", [
            ("startPage", googlePositiveFileIndex),
            ("endPage", googlePositiveFileIndex),
            ("contentLayers", googleFileLayers(["PAGE_IMAGE", "PAGE_TEXT"]))
        ]),
        ("spreadsheetMetadata", [
            ("sheetIndex", googlePositiveFileIndex),
            ("visibleCells", googleFileString),
            ("contentLayers", googleFileLayers(["DATA", "FORMULAS", "VISUAL"]))
        ]),
        ("audioMetadata", googleInspectionOffsets),
        ("videoMetadata", googleInspectionOffsets + [
            ("fps", googleFileFrameRate),
            ("contentLayers", googleFileLayers(["FRAMES", "AUDIO", "TRANSCRIPT"]))
        ])
    ]
    var result: [String: JSONValue] = [:]
    if let value = options["mediaProcessing"] {
        guard let mode = value.stringValue, GoogleFilePartOptions.MediaProcessing(rawValue: mode) != nil else {
            throw googleInvalidFileOption("mediaProcessing", expected: "AUTO, AGENTIC or STATIC")
        }
        result["mediaProcessing"] = value
    }
    for (key, fields) in specs {
        guard let value = options[key], value != .null else { continue }
        let validated = try googleInspectionObject(value, argument: key, fields: fields)
        if key == "imageMetadata", validated["referenceType"] == nil {
            throw googleInvalidFileOption("imageMetadata.referenceType", expected: "BASE_IMAGE or MASK")
        }
        if key == "mediaResolution", validated["level"] == nil {
            throw googleInvalidFileOption("mediaResolution.level", expected: "a supported media resolution")
        }
        result[key] = .object(validated)
    }
    return result
}

typealias GoogleInspectionField = (String, @Sendable (JSONValue) -> Bool)

let googleInspectionOffsets: [GoogleInspectionField] = [
    ("startOffset", googleFileString),
    ("endOffset", googleFileString)
]

func googleInspectionObject(
    _ value: JSONValue,
    argument: String,
    fields: [GoogleInspectionField]
) throws -> [String: JSONValue] {
    guard let object = value.objectValue else {
        throw googleInvalidFileOption(argument, expected: "an object")
    }
    var result: [String: JSONValue] = [:]
    for (key, accept) in fields {
        guard let field = object[key] else { continue }
        guard accept(field) else {
            throw googleInvalidFileOption("\(argument).\(key)", expected: "a supported inspection value")
        }
        result[key] = field
    }
    return result
}

func googleInvalidFileOption(_ argument: String, expected: String) -> AIError {
    .invalidArgument(argument: argument, message: "Google file inspection option \(argument) requires \(expected).")
}

func googleFileString(_ value: JSONValue) -> Bool {
    value.stringValue != nil
}

func googleStringIn(_ values: Set<String>) -> @Sendable (JSONValue) -> Bool {
    { value in value.stringValue.map(values.contains) == true }
}

func googleFileLayers(_ allowed: Set<String>) -> @Sendable (JSONValue) -> Bool {
    { value in value.arrayValue?.allSatisfy(googleStringIn(allowed)) == true }
}

func googlePositiveFileIndex(_ value: JSONValue) -> Bool {
    guard let number = value.doubleValue else { return false }
    return number.isFinite && number >= 1 && number.rounded(.towardZero) == number
}

func googleFileFrameRate(_ value: JSONValue) -> Bool {
    guard let fps = value.doubleValue else { return false }
    return fps.isFinite && fps > 0 && fps <= 24
}
