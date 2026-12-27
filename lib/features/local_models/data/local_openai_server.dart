/// Pure-Dart OpenAI-compatible HTTP server exposing the currently loaded
/// local AI model (`.gguf` via `llama.cpp` Vulkan/RPC or Google LiteRT-LM /
/// Gemini Nano). Stubbed on Web.
library;

export 'local_openai_server_stub.dart'
    if (dart.library.io) 'local_openai_server_io.dart';
