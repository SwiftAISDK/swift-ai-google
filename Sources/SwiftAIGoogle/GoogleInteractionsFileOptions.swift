import Foundation
import SwiftAIProvider

/// File inspection options for Gemini Interactions. Pass `jsonValue` under
/// the file part's `providerMetadata["google"]`.
public struct GoogleInteractionsFileOptions: Equatable, Sendable {
    public enum Resolution: String, Sendable {
        case low, medium, high
    }

    public enum Processing: Equatable, Sendable {
        case auto
        case agentic
        case `static`
        case selection(StaticSelection)

        var jsonValue: JSONValue {
            switch self {
            case .auto: "auto"
            case .agentic: "agentic"
            case .static: "static"
            case let .selection(value): value.jsonValue
            }
        }
    }

    public struct PageOptions: Equatable, Sendable {
        public enum ContentLayer: String, Sendable {
            case pageImage = "page_image"
            case pageText = "page_text"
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

    public struct SpreadsheetOptions: Equatable, Sendable {
        public enum ContentLayer: String, Sendable {
            case data, formulas, visual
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

    public struct StaticSelection: Equatable, Sendable {
        public enum ContentLayer: String, Sendable {
            case frames, audio, transcript
        }

        public var pageOptions: PageOptions?
        public var spreadsheetOptions: SpreadsheetOptions?
        /// Nonnegative starting offset in seconds.
        public var startOffset: Double?
        /// Nonnegative ending offset in seconds.
        public var endOffset: Double?
        /// Frames per second in (0, 24].
        public var fps: Double?
        public var contentLayers: [ContentLayer]?

        public init(
            pageOptions: PageOptions? = nil,
            spreadsheetOptions: SpreadsheetOptions? = nil,
            startOffset: Double? = nil,
            endOffset: Double? = nil,
            fps: Double? = nil,
            contentLayers: [ContentLayer]? = nil
        ) {
            self.pageOptions = pageOptions
            self.spreadsheetOptions = spreadsheetOptions
            self.startOffset = startOffset
            self.endOffset = endOffset
            self.fps = fps
            self.contentLayers = contentLayers
        }

        var jsonValue: JSONValue {
            .object([
                "type": "static",
                "pageOptions": pageOptions?.jsonValue,
                "spreadsheetOptions": spreadsheetOptions?.jsonValue,
                "startOffset": startOffset.map(JSONValue.number),
                "endOffset": endOffset.map(JSONValue.number),
                "fps": fps.map(JSONValue.number),
                "contentLayers": contentLayers.map { .array($0.map(\.rawValue)) }
            ])
        }
    }

    public enum ReferenceType: String, Sendable {
        case baseImage = "base_image"
        case mask
    }

    public var referenceType: ReferenceType?
    public var resolution: Resolution?
    public var processing: Processing?

    public init(resolution: Resolution? = nil, processing: Processing? = nil, referenceType: ReferenceType? = nil) {
        self.referenceType = referenceType
        self.resolution = resolution
        self.processing = processing
    }

    public var jsonValue: JSONValue {
        .object([
            "referenceType": referenceType.map { .string($0.rawValue) },
            "resolution": resolution.map { .string($0.rawValue) },
            "processing": processing?.jsonValue
        ])
    }
}

func googleInteractionsFileFields(
    _ providerMetadata: [String: JSONValue],
    kind: String,
    mediaResolution: String?
) throws -> [String: JSONValue] {
    let options = providerMetadata["google"]
    var fields: [String: JSONValue] = [:]
    let resolution = options?["resolution"].flatMap { $0 == .null ? nil : $0 }
    if let resolution, !googleStringIn(["low", "medium", "high"])(resolution) {
        throw googleInvalidFileOption("resolution", expected: "low, medium, or high")
    }
    if kind != "audio" {
        fields["resolution"] = resolution ?? mediaResolution.map(JSONValue.string)
    }
    if let processing = options?["processing"], processing != .null {
        let validated = try googleInteractionsProcessing(processing)
        if kind != "image" { fields["processing"] = validated }
    }
    return fields
}

private func googleInteractionsProcessing(_ raw: JSONValue) throws -> JSONValue {
    if googleStringIn(["auto", "agentic", "static"])(raw) { return raw }
    guard let object = raw.objectValue, object["type"]?.stringValue == "static" else {
        throw googleInvalidFileOption("processing", expected: "auto, agentic, static, or a static selection")
    }
    let options = try googleInspectionObject(raw, argument: "processing", fields: [
        ("startOffset", googleValidInteractionOffset),
        ("endOffset", googleValidInteractionOffset),
        ("fps", googleFileFrameRate),
        ("contentLayers", googleFileLayers(["frames", "audio", "transcript"]))
    ])
    var wire: [String: JSONValue] = ["type": "static"]
    wire["start_offset"] = options["startOffset"]?.doubleValue.map(googleInteractionsDuration)
    wire["end_offset"] = options["endOffset"]?.doubleValue.map(googleInteractionsDuration)
    wire["fps"] = options["fps"]
    wire["content_layers"] = options["contentLayers"]
    if let pageOptions = object["pageOptions"] {
        let page = try googleInspectionObject(pageOptions, argument: "processing.pageOptions", fields: [
            ("startPage", googlePositiveFileIndex),
            ("endPage", googlePositiveFileIndex),
            ("contentLayers", googleFileLayers(["page_image", "page_text"]))
        ])
        let fields = ["start_page": page["startPage"], "end_page": page["endPage"], "content_layers": page["contentLayers"]]
        wire["page_options"] = .object(fields)
    }
    if let spreadsheetOptions = object["spreadsheetOptions"] {
        let spreadsheet = try googleInspectionObject(spreadsheetOptions, argument: "processing.spreadsheetOptions", fields: [
            ("sheetIndex", googlePositiveFileIndex),
            ("visibleCells", googleFileString),
            ("contentLayers", googleFileLayers(["data", "formulas", "visual"]))
        ])
        let fields = [
            "sheet_index": spreadsheet["sheetIndex"],
            "visible_cells": spreadsheet["visibleCells"],
            "content_layers": spreadsheet["contentLayers"]
        ]
        wire["spreadsheet_options"] = .object(fields)
    }
    return .object(wire)
}

private func googleValidInteractionOffset(_ value: JSONValue) -> Bool {
    guard let seconds = value.doubleValue else { return false }
    return seconds.isFinite && seconds >= 0
}

private func googleInteractionsDuration(_ seconds: Double) -> JSONValue {
    let value = Int(exactly: seconds).map(String.init) ?? String(seconds)
    return .string(value + "s")
}
