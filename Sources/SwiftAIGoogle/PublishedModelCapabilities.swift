import SwiftAIProvider

/// Endpoint metadata from the published npm model catalog. No credentials are required.
public func googleModelCapabilities(_ modelID: String) -> AIModelCapabilityDescription? {
    publishedModelCatalog.description(for: modelID)
}

// Source: @ai-sdk/google@4.0.149 published model capability lookup.
private let publishedModelCatalog = try! AIModelCapabilityCatalog(
    provider: "google",
    groupsJSON: #"""
    [
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": false,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": false,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": false,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "aqa",
          "deep-research-max-preview-04-2026",
          "deep-research-preview-04-2026",
          "deep-research-pro-preview-12-2025",
          "gemma-3-12b-it",
          "gemma-3-1b-it",
          "gemma-3-27b-it",
          "gemma-3-4b-it",
          "gemma-3n-e2b-it",
          "gemma-3n-e4b-it"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": false,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": false,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": true,
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-2.0-flash"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": false,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": false,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-2.0-flash-001",
          "gemini-2.0-flash-lite",
          "gemini-2.0-flash-lite-001",
          "nano-banana-pro-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-2.5-computer-use-preview-10-2025",
          "gemini-2.5-flash-native-audio-preview-12-2025"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": false,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-2.5-flash"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          },
          "image": {
            "capabilities": {},
            "operation": "image"
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-2.5-flash-image"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": false,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": false
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": {
                  "condition": "Only TEXT output is supported."
                }
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": {
                  "condition": "Supports thinkingBudget and includeThoughts, but not thinkingLevel."
                }
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-2.5-flash-lite"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": true,
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-2.5-flash-lite-preview-06-17"
        ]
      },
      {
        "endpoints": {
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-2.5-flash-lite-preview-09-2025",
          "gemini-2.5-flash-preview-09-2025",
          "lyria-3-clip-preview",
          "lyria-3-pro-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-2.5-flash-native-audio-latest",
          "gemini-2.5-flash-native-audio-preview-09-2025"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          },
          "speech": {
            "capabilities": {},
            "operation": "speech"
          }
        },
        "modelIDs": [
          "gemini-2.5-flash-preview-tts"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 32768,
                "minBudget": 128,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": false,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-2.5-pro"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 32768,
                "minBudget": 128,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          },
          "speech": {
            "capabilities": {},
            "operation": "speech"
          }
        },
        "modelIDs": [
          "gemini-2.5-pro-preview-tts"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3-flash-preview",
          "gemini-3.5-flash",
          "gemini-3.6-flash"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": false,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 32768,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": false,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": false,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": true
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": false
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": {
                  "condition": "Supports TEXT, IMAGE, or TEXT and IMAGE together. AUDIO output is not supported."
                }
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "image": {
            "capabilities": {},
            "operation": "image"
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3-pro-image-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3-pro-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": false,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": false,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": true
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": {
                  "condition": "Supports TEXT, IMAGE, or TEXT and IMAGE together. AUDIO output is not supported."
                }
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "image": {
            "capabilities": {},
            "operation": "image"
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3.1-flash-image-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3.1-flash-lite-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": "unknown",
                "mixed": true,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": true,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          },
          "speech": {
            "capabilities": {},
            "operation": "speech"
          }
        },
        "modelIDs": [
          "gemini-3.1-flash-tts-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": {
                  "condition": "Supports thinking levels and positive budgets. A thinkingBudget of 0 is not supported."
                }
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3.1-pro-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": "unknown",
                "mixed": true,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": true,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-3.1-pro-preview-customtools",
          "gemini-flash-latest"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": {
                  "condition": "Supports thinking levels and positive budgets. A thinkingBudget of 0 is not supported."
                }
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3.5-flash-lite"
        ]
      },
      {
        "endpoints": {
          "speechTranslation": {
            "capabilities": {},
            "operation": "speechTranslation"
          }
        },
        "modelIDs": [
          "gemini-3.5-live-translate-preview"
        ]
      },
      {
        "endpoints": {
          "transcription": {
            "capabilities": {},
            "operation": "transcription"
          }
        },
        "modelIDs": [
          "gemini-3.5-transcribe",
          "gemini-3.5-transcribe-live"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-3.7-flash",
          "gemini-3.8-flash"
        ]
      },
      {
        "endpoints": {
          "speech": {
            "capabilities": {},
            "operation": "speech"
          }
        },
        "modelIDs": [
          "gemini-3.8-flash-lite-tts",
          "gemini-3.8-flash-tts"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-4-argon"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": true
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-4-carbon"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "low",
                  "medium",
                  "high",
                  "xhigh"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": true
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-4-hydrogen",
          "gemini-4-neon"
        ]
      },
      {
        "endpoints": {
          "decision": {
            "capabilities": {},
            "operation": "decision"
          }
        },
        "modelIDs": [
          "gemini-decision-1",
          "gemini-decision-2"
        ]
      },
      {
        "endpoints": {
          "embedding": {
            "capabilities": {},
            "operation": "embedding"
          }
        },
        "modelIDs": [
          "gemini-embedding-001",
          "gemini-embedding-2",
          "gemini-embedding-2-preview"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": "unknown",
                "mixed": true,
                "providerTools": true,
                "streaming": "unknown",
                "thoughtSignatures": true,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-flash-lite-latest",
          "gemini-pro-latest"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": true,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "low",
                  "medium",
                  "high",
                  "xhigh"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": true
              },
              "systemInput": false,
              "tools": {
                "codeExecution": true,
                "fileSearch": true,
                "functionResponseParts": true,
                "googleSearch": true,
                "mixed": true,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": true,
                "urlContext": true,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": {
                  "condition": "The Gemini API accepts imageSize, but does not support aspectRatio for this model. Image generation was not verified."
                }
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": true
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "interactions": {
            "capabilities": {
              "systemInput": true
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-helium"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": true,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "minBudget": 0,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": {
                  "condition": "Only supported on the Vertex AI API."
                },
                "temperature": true,
                "topK": true,
                "topP": true
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": false,
                "fileSearch": true,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": true,
                "thoughtSignatures": false,
                "urlContext": false,
                "usage": true
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": true
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": {
                  "condition": "Supports IMAGE or TEXT and IMAGE together. TEXT-only output was not confirmed; AUDIO output is not supported."
                }
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "image": {
            "capabilities": {},
            "operation": "image"
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-nano-banana-2.1"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": false,
                "externalFileUrls": true,
                "image": true
              },
              "objectGeneration": false,
              "reasoning": {
                "efforts": [
                  "minimal",
                  "medium",
                  "high"
                ],
                "maxBudget": 24576,
                "support": true
              },
              "sampling": {
                "logprobs": false,
                "penalties": "unknown",
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": false,
                "fileSearch": false,
                "functionResponseParts": false,
                "googleSearch": true,
                "mixed": false,
                "providerTools": true,
                "streaming": false,
                "thoughtSignatures": false,
                "urlContext": false,
                "usage": false
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": true
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": true
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": true
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": true
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": true
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": true
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": {
                  "condition": "Supports IMAGE or TEXT and IMAGE together. TEXT-only output was not confirmed; AUDIO output is not supported."
                }
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": true
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": true
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": true
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": true
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": true
              }
            }
          },
          "image": {
            "capabilities": {},
            "operation": "image"
          },
          "interactions": {
            "capabilities": {
              "systemInput": false
            },
            "operation": "language"
          }
        },
        "modelIDs": [
          "gemini-nano-banana-3"
        ]
      },
      {
        "endpoints": {
          "generateContent": {
            "capabilities": {
              "inputs": {
                "audio": "unknown",
                "externalFileUrls": true,
                "image": "unknown"
              },
              "objectGeneration": "unknown",
              "reasoning": {
                "maxBudget": 24576,
                "minBudget": 0,
                "support": "unknown"
              },
              "sampling": {
                "logprobs": false,
                "penalties": true,
                "temperature": "unknown",
                "topK": "unknown",
                "topP": "unknown"
              },
              "structuredOutput": {
                "withFunctionTools": false
              },
              "systemInput": false,
              "tools": {
                "codeExecution": "unknown",
                "fileSearch": false,
                "functionResponseParts": false,
                "googleSearch": "unknown",
                "mixed": false,
                "providerTools": false,
                "streaming": "unknown",
                "thoughtSignatures": false,
                "urlContext": "unknown",
                "usage": "unknown"
              }
            },
            "operation": "language",
            "providerOptions": {
              "audioTimestamp": {
                "description": "Enable timestamp understanding for audio.",
                "support": "unknown"
              },
              "cacheControl": {
                "description": "Request-level context caching control.",
                "support": "unknown"
              },
              "cachedContent": {
                "description": "Cached content to use as request context.",
                "support": "unknown"
              },
              "continuationToken": {
                "description": "Resume a response using its continuation token.",
                "support": "unknown"
              },
              "imageConfig": {
                "description": "Image generation configuration.",
                "support": "unknown"
              },
              "labels": {
                "description": "Billing labels. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "mediaResolution": {
                "description": "Resolution used to process media inputs.",
                "support": "unknown"
              },
              "requestType": {
                "description": "Request routing type. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "responseModalities": {
                "description": "Response modalities to generate.",
                "support": "unknown"
              },
              "retrievalConfig": {
                "description": "Retrieval configuration for tools.",
                "support": "unknown"
              },
              "safetySettings": {
                "description": "Safety settings for the request.",
                "support": "unknown"
              },
              "serviceTier": {
                "description": "Service tier. Gemini API only.",
                "support": {
                  "condition": "Only supported on the Gemini API."
                }
              },
              "sharedRequestType": {
                "description": "Shared PayGo tier. Vertex AI only.",
                "support": {
                  "condition": "Only supported on the Vertex AI API."
                }
              },
              "streamFunctionCallArguments": {
                "description": "Stream function arguments. Vertex AI only.",
                "support": {
                  "condition": "Only supported for streaming requests on the Vertex AI API with Gemini 3 or newer."
                }
              },
              "structuredOutputs": {
                "description": "Whether to send the JSON response schema.",
                "support": "unknown"
              },
              "thinkingConfig": {
                "description": "Thinking budget, level, and thought output.",
                "support": "unknown"
              },
              "threshold": {
                "description": "Default threshold for configurable safety categories.",
                "support": "unknown"
              }
            }
          }
        },
        "modelIDs": [
          "gemini-robotics-er-1.5-preview"
        ]
      },
      {
        "endpoints": {
          "video": {
            "capabilities": {},
            "operation": "video"
          }
        },
        "modelIDs": [
          "veo-2.0-generate-001",
          "veo-3.0-fast-generate-001",
          "veo-3.0-generate-001",
          "veo-3.1-fast-generate-preview",
          "veo-3.1-generate",
          "veo-3.1-generate-preview",
          "veo-3.1-lite-generate-preview"
        ]
      }
    ]
    """#
)
