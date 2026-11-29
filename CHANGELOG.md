# Changelog

## 1.6.0

- Select document pages or layers, spreadsheet cells, audio offsets, video frames and per-file rendering resolution with typed file-part metadata. Gemini Interactions preserves document and audio inside ordered top-level function results, including during history compaction. Reject malformed inspection settings before transport. Gemini Nano Banana 2.1 respects its per-model function tool limits while qualifying custom models retain the family fallbacks. Reviewed npm @ai-sdk/google 4.0.124 to 4.0.128. Offline validation passed with 56 owning packages, 3839 reported owning tests, 1761 compatibility tests and 55 tooling tests. The source audit records matching-release changes and retained coverage gaps. Paid provider calls were skipped.
  Compatibility: Add public GoogleFilePartOptions and GoogleInteractionsFileOptions, and an overload for additional GoogleVideoMetadata layers. Existing callers keep their selectors. Invalid per-file Interactions processing now fails before submission to avoid sending the whole file. Tool result replay sends native top-level function_result steps.
