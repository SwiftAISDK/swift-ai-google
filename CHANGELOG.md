# Changelog

## 1.8.0

- Support Gemini Nano Banana 3, 8K output, image tasks, base images and masks. Preserve signed built-in tool calls, errors and MCP identity in Interactions history and streams.
  Compatibility: Image references are language model file options. The image model still rejects a separate mask. Unknown provider-executed tools are dropped with warnings. Client functions retain their own step types.
