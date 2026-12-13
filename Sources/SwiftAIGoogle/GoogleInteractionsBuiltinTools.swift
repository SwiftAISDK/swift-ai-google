import SwiftAIProvider

/// Starts and deltas may carry different pieces of the signed step.
struct GoogleBuiltinToolMetadata {
    private var fields: [String: JSONValue] = [:]

    init(_ step: JSONValue, interactionID: String?) {
        merge(step, interactionID: interactionID)
    }

    mutating func merge(_ step: JSONValue, interactionID: String?) {
        if let interactionID { fields["interactionId"] = .string(interactionID) }
        if let signature = nonempty(step["signature"]) { fields["signature"] = signature }
        if let serverName = nonempty(step["server_name"]) { fields["serverName"] = serverName }
        if step["type"]?.stringValue?.hasSuffix("_call") == true, let searchType = nonempty(step["search_type"]) {
            fields["searchType"] = searchType
        }
    }

    var providerMetadata: [String: JSONValue] {
        fields.isEmpty ? [:] : ["google": .object(fields)]
    }
}

private func nonempty(_ value: JSONValue?) -> JSONValue? {
    value?.stringValue?.isEmpty == false ? value : nil
}

/// Keep MCP identity across assistant messages. An MCP tool can have the
/// same name as a Google built-in and its result can omit the server name.
struct GoogleBuiltinToolReplay {
    private var mcpCallIDs: Set<String> = []
    private var servers: [String: JSONValue] = [:]

    mutating func call(_ call: AIToolCall, arguments: JSONValue, warnings: inout [AIWarning]) -> JSONValue? {
        let google = call.providerMetadata["google"]
        var step: [String: JSONValue] = ["id": .string(call.id), "arguments": arguments]
        step["signature"] = nonempty(google?["signature"])
        let server = nonempty(google?["serverName"])
        if server != nil || call.name == "mcp_server_tool" {
            mcpCallIDs.insert(call.id)
            servers[call.id] = server
            step["type"] = "mcp_server_tool_call"
            step["name"] = .string(call.name)
            step["server_name"] = server
        } else if googleInteractionsBuiltinToolCallTypes.contains(call.name + "_call") {
            step["type"] = .string(call.name + "_call")
            if call.name == "google_search" { step["search_type"] = nonempty(google?["searchType"]) }
            if call.name == "file_search" { step["arguments"] = nil }
        } else {
            warnings.append(.init(type: "other", message: "google.interactions: unsupported provider-executed tool call \"\(call.name)\"; part dropped."))
            return nil
        }
        return .object(step)
    }

    func result(_ result: AIToolResult, warnings: inout [AIWarning]) -> JSONValue? {
        let google = result.providerMetadata["google"]
        let server = nonempty(google?["serverName"]) ?? servers[result.toolCallID]
        var step: [String: JSONValue] = ["call_id": .string(result.toolCallID)]
        step["signature"] = nonempty(google?["signature"])
        let output = result.modelOutput ?? result.result
        let value: JSONValue
        var isError = result.isError
        switch output["type"]?.stringValue {
        case "error-json", "error-text":
            isError = true
            value = output["value"] ?? .null
        case "json", "text", "content":
            value = output["value"] ?? .null
        case "execution-denied":
            isError = true
            value = output["reason"] ?? "Tool execution denied by user."
        default:
            value = output
        }
        if isError { step["is_error"] = true }
        if server != nil || mcpCallIDs.contains(result.toolCallID) || result.toolName == "mcp_server_tool" {
            step["type"] = "mcp_server_tool_result"
            step["server_name"] = server
            step["name"] = .string(result.toolName)
            step["result"] = value
        } else if googleInteractionsBuiltinToolResultTypes.contains(result.toolName + "_result") {
            step["type"] = .string(result.toolName + "_result")
            if result.toolName == "code_execution" {
                if value != .null { step["result"] = (value.stringValue ?? googleJSONString(value)).map(JSONValue.string) }
            } else if value.arrayValue != nil {
                step["result"] = value
            }
        } else {
            warnings.append(.init(type: "other", message: "google.interactions: unsupported assistant tool-result \"\(result.toolName)\"; part dropped."))
            return nil
        }
        return .object(step)
    }
}
