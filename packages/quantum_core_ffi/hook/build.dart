/// Dart Native Assets / Build Hook for `quantum_core_ffi`.
///
/// NOTE: On Android CI (`build-apk.yml`), `cargo-ndk` prebuilds
/// `android/app/src/main/jniLibs/<abi>/libquantum_core.so` for all 3 ABIs.
/// This hook is intended for local desktop/host `flutter run` and `dart test`
/// builds once `hooks`/`code_assets` are enabled in `packages/quantum_core_ffi/pubspec.yaml`.
///
/// To activate:
/// 1. Add `hooks: ^2.0.2` and `code_assets: ^1.2.1` to `packages/quantum_core_ffi/pubspec.yaml`.
/// 2. Remove the manual `configureLibraryPath` override if desired.
library;

import 'dart:io';

Future<void> main(List<String> args) async {
  // Intentionally checks for prebuilt release library before invoking cargo.
  final crateDir = Directory('../../rust/quantum_core');
  if (!crateDir.existsSync()) {
    stderr.writeln('quantum_core crate not found at ${crateDir.path}');
    return;
  }
  final ext = Platform.isWindows
      ? 'dll'
      : Platform.isMacOS
          ? 'dylib'
          : 'so';
  final prebuilt = File(
    '${crateDir.path}/target/release/${Platform.isWindows ? '' : 'lib'}quantum_core.$ext',
  );
  if (prebuilt.existsSync()) {
    return;
  }
  final result = await Process.run(
    'cargo',
    const ['build', '--release'],
    workingDirectory: crateDir.path,
  );
  if (result.exitCode != 0) {
    stderr.writeln('cargo build --release failed:\n${result.stderr}');
    exit(result.exitCode);
  }
}
