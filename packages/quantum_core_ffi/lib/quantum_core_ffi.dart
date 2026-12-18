/// High-performance native Rust FFI engine for QuantumIDE.
///
/// Automatically uses `dart:ffi` (`libquantum_core`) on Android/Linux/Windows/
/// macOS/iOS and cleanly stubs out on Web (`dart2js` / `dart2wasm`).
library;

export 'src/models.dart';
export 'src/stub_bridge.dart' if (dart.library.ffi) 'src/native_bridge.dart';
