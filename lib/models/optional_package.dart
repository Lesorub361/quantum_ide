import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/core/utils/shell_utils.dart';

class OptionalPackage {
  final String id;
  final String name;
  final String description;
  final String command;
  final IconData icon;
  final String category;
  final String? version;
  final bool isPreinstalledInImage;
  bool isInstalled;
  bool isInstalling;

  OptionalPackage({
    required this.id,
    required this.name,
    required this.description,
    required this.command,
    required this.icon,
    this.category = 'Tools',
    this.version,
    this.isPreinstalledInImage = false,
    this.isInstalled = false,
    this.isInstalling = false,
  });
}

/// Minimal set of packages actually required to build a Flutter release APK
/// on an Android/ARM64 device. Everything else (Box64, Vulkan, LSPs, AI CLI
/// agents, …) is optional and lives in the general catalog only.
const apkBuildPackageIds = <String>{
  'flutter',
  'android-sdk',
  'android-sdk-tools-arm64',
  'openjdk-17',
  'gradle-8.13',
  'ndk-r28b',
  'cmake-3.31',
  'apk-signing-tools',
  'build-essential',
  'build-fix',
  'flutter-release-engine',
  'build-clean',
};

/// Configures APT for Android PRoot / non-merged-`/usr` containers:
/// - disables `Recommends`/`Suggests` globally so desktop/systemd chains are
///   never dragged in by CLI packages;
/// - pins `systemd` / `udev` / `networkd-dispatcher` out with `Pin: version *`
///   (`Pin-Priority: -1`) BEFORE `dpkg --configure -a` and `apt-get install -f`
///   so Ubuntu 24.04 `systemd.preinst` never aborts with exit code 100;
/// - purges any previously half-unpacked `systemd*.deb` archives so users who
///   already hit the error self-heal automatically.
const String aptProotGuardShell =
    'mkdir -p /etc/apt/apt.conf.d /etc/apt/preferences.d 2>/dev/null || true ; '
    'printf "APT::Install-Recommends \\"false\\";\\nAPT::Install-Suggests \\"false\\";\\nAPT::Sandbox::User \\"root\\";\\n" > /etc/apt/apt.conf.d/99quantum-proot 2>/dev/null || true ; '
    'printf "Package: systemd systemd-sysv systemd-resolved systemd-timesyncd systemd-udev udev systemd-boot systemd-container systemd-coredump libpam-systemd networkd-dispatcher\\nPin: version *\\nPin-Priority: -1\\n" > /etc/apt/preferences.d/quantum-no-systemd 2>/dev/null || true ; '
    'rm -f /var/cache/apt/archives/systemd*.deb /var/cache/apt/archives/udev*.deb 2>/dev/null || true ; '
    'dpkg --remove --force-all systemd systemd-sysv systemd-resolved systemd-timesyncd systemd-udev udev 2>/dev/null || true ; ';

/// Sentinel placed at the very end of [aptProotPrefix] so Desktop PC and
/// Native Root command translators strip the entire PRoot prelude cleanly and
/// never touch a desktop host's `systemd`.
const String aptPrefixEndMarker = ': quantum-apt-ready ; ';

final String aptProotPrefix =
    'export HOME=/root ; export USER=root ; export DEBIAN_FRONTEND=noninteractive ; '
    'rm -f /var/lib/apt/lists/lock /var/cache/apt/archives/lock /var/lib/dpkg/lock /var/lib/dpkg/lock-frontend 2>/dev/null ; '
    '$aptProotGuardShell'
    'dpkg --remove --force-all linux-libc-dev 2>/dev/null || : ; '
    'dpkg --configure -a 2>/dev/null || : ; '
    'apt-get install -f -y --no-install-recommends 2>/dev/null || : ; '
    '(apt-get update -o Acquire::Retries=1 2>/dev/null || apt-get update 2>/dev/null) ; '
    'apt-get install -y --no-install-recommends ca-certificates 2>/dev/null || true ; '
    'apt-get install -y --no-install-recommends systemd-standalone-sysusers 2>/dev/null || apt-get install -y --no-install-recommends opensysusers 2>/dev/null || true ; '
    '$aptPrefixEndMarker';

final String _aptPrefix = aptProotPrefix;

/// Removes Android PRoot-specific APT prelude (systemd pin, dpkg force-remove,
/// lock cleanup, `/root` env exports) so Desktop Linux and Native Root hosts
/// never run PRoot workarounds against their own OS.
String stripProotAptPrefix(String command) {
  var out = command
      .replaceAll(aptProotPrefix, '')
      .replaceAll(aptProotGuardShell, '');

  if (out.contains(aptPrefixEndMarker)) {
    final idx = out.lastIndexOf(aptPrefixEndMarker);
    out = out.substring(idx + aptPrefixEndMarker.length);
  } else if (out.contains('ca-certificates 2>/dev/null || true ; ')) {
    const legacyMarker = 'ca-certificates 2>/dev/null || true ; ';
    final idx = out.lastIndexOf(legacyMarker);
    out = out.substring(idx + legacyMarker.length);
  } else if (out.contains('kill -9 \$(pgrep') ||
      out.contains('quantum-no-systemd') ||
      out.contains('99quantum-proot')) {
    final parts = out.split(' ; ');
    out = parts
        .where((part) =>
            !part.contains('pgrep') &&
            !part.contains('/var/lib/') &&
            !part.contains('/var/cache/') &&
            !part.contains('dpkg --configure') &&
            !part.contains('dpkg --remove') &&
            !part.contains('apt-get install -f') &&
            !part.contains('quantum-no-systemd') &&
            !part.contains('99quantum-proot') &&
            !part.contains('export HOME=/root') &&
            !part.contains('export USER=root'))
        .join(' ; ');
  }

  return out.trimLeft();
}

/// Node 24 LTS (>=24.22.3) or Node 26 LTS (>=26.13.1).
/// `@deepseek-ai/dsh@latest` (`0.4.0-rc.1`+) requires `^24.22.3 || >=26.13.1`.
/// Automatically installs/upgrades Node 24 via NodeSource (with `n 24` fallback)
/// so one-click install works cleanly even on older Node 20 images.
final String ensureNodeLtsShell =
    'export PATH="\$PATH:/usr/local/bin:/usr/bin:/usr/local/lib/nodejs/bin"; '
    'ver=\$(node -v 2>/dev/null | tr -d v); '
    'major=\$(printf %s "\$ver" | cut -d. -f1); '
    'minor=\$(printf %s "\$ver" | cut -d. -f2); '
    'patch=\$(printf %s "\$ver" | cut -d. -f3); '
    '_need_node=0; '
    'if [ -z "\$ver" ]; then _need_node=1; '
    'elif [ "\$major" = 24 ]; then '
    '  if [ "\${minor:-0}" -lt 22 ] || { [ "\${minor:-0}" -eq 22 ] && [ "\${patch:-0}" -lt 3 ]; }; then _need_node=1; fi; '
    'elif [ "\$major" = 26 ]; then '
    '  if [ "\${minor:-0}" -lt 13 ] || { [ "\${minor:-0}" -eq 13 ] && [ "\${patch:-0}" -lt 1 ]; }; then _need_node=1; fi; '
    'else _need_node=1; fi; '
    'if [ "\$_need_node" = 1 ]; then '
    '  echo "Обновляю Node.js до 24 LTS (>=24.22.3), сейчас: \${ver:-нет}..."; '
    '  apt-get install -y --no-install-recommends curl ca-certificates 2>/dev/null || true; '
    '  (curl -4 -fsSL https://deb.nodesource.com/setup_24.x || curl -fsSL https://deb.nodesource.com/setup_24.x) | bash - && apt-get install -y --no-install-recommends nodejs || true; '
    '  hash -r; '
    '  ver=\$(node -v 2>/dev/null | tr -d v); '
    '  major=\$(printf %s "\$ver" | cut -d. -f1); '
    '  minor=\$(printf %s "\$ver" | cut -d. -f2); '
    '  patch=\$(printf %s "\$ver" | cut -d. -f3); '
    '  if [ "\$major" != 24 ] || [ "\${minor:-0}" -lt 22 ] || { [ "\${minor:-0}" -eq 22 ] && [ "\${patch:-0}" -lt 3 ]; }; then '
    '    if ! command -v n >/dev/null 2>&1; then npm install -g n || exit 1; fi; '
    '    N_PREFIX=/usr/local n 24 || exit 1; '
    '    hash -r; '
    '  fi; '
    '  echo "Node.js готов: \$(node -v)"; '
    'fi; hash -r; ';

final String _ensureCmdlineTools = '(if [ ! -f /root/android-sdk/cmdline-tools/latest/bin/sdkmanager ]; then '
    'mkdir -p /root/android-sdk/cmdline-tools /tmp/cmdline-extracted && '
    '$aptProotGuardShell'
    'dpkg --remove --force-all linux-libc-dev 2>/dev/null || : ; '
    'dpkg --configure -a 2>/dev/null || : ; '
    'apt-get install -f -y --no-install-recommends 2>/dev/null || : ; '
    '(which wget >/dev/null 2>&1 && which curl >/dev/null 2>&1 && which unzip >/dev/null 2>&1 || (apt-get update && apt-get install -y --no-install-recommends wget curl unzip openjdk-17-jdk-headless ca-certificates)) && '
    '(wget -qO /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip || curl -fL --retry 3 -o /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip) && '
    'rm -rf /root/android-sdk/cmdline-tools/latest && '
    'unzip -qo /tmp/cmdline-tools.zip -d /tmp/cmdline-extracted && '
    'mkdir -p /root/android-sdk/cmdline-tools/latest && '
    '(if [ -d /tmp/cmdline-extracted/cmdline-tools ]; then cp -r /tmp/cmdline-extracted/cmdline-tools/* /root/android-sdk/cmdline-tools/latest/; else cp -r /tmp/cmdline-extracted/* /root/android-sdk/cmdline-tools/latest/; fi) && '
    'chmod +x /root/android-sdk/cmdline-tools/latest/bin/* 2>/dev/null || : ; '
    'rm -rf /tmp/cmdline-tools.zip /tmp/cmdline-extracted; fi) && '
    '[ -f /root/android-sdk/cmdline-tools/latest/bin/sdkmanager ]';

final String _sdkPrefix = '$_ensureCmdlineTools && '
    'export JAVA_HOME=\${JAVA_HOME:-\$(ls -d /usr/lib/jvm/java-17-openjdk-* /usr/lib/jvm/java-21-openjdk-* /usr/lib/jvm/java-*-openjdk-* 2>/dev/null | head -n 1)} && '
    'export PATH=\$JAVA_HOME/bin:/root/android-sdk/cmdline-tools/latest/bin:\$PATH && '
    'mkdir -p /root/android-sdk/licenses && '
    '(printf "24333f8a63b6825ea9c5514f83c2829b004d1fee\\nd56f5187479451eabf01fb78af6dfcb131a6481e\\n2fa2d150aa0a1204d10e5ed57ab8369e7b50077c\\n" > /root/android-sdk/licenses/android-sdk-license) && '
    '(printf "84831b9409646a918e30573bab4c9c91346d8abd\\n" > /root/android-sdk/licenses/android-sdk-preview-license) && '
    '(printf "859f317696f67ef3d7f30a50a5560e7834b43903\\n" > /root/android-sdk/licenses/android-sdk-arm-dbt-license) && '
    '(yes 2>/dev/null | /root/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/root/android-sdk --licenses >/dev/null 2>&1 || :) && '
    '/root/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/root/android-sdk';

String _cmakeArm64Command(String version, String sdkDirName) {
  final qVersion = shellQuote(version);
  final qSdkDir = shellQuote(sdkDirName);
  return '${_aptPrefix}CM_VER=$qVersion && SDK_DIR=$qSdkDir && '
      'apt-get install -y --no-install-recommends curl wget tar ninja-build ca-certificates && '
      'mkdir -p "/opt/cmake-\$CM_VER" "/root/android-sdk/cmake/\$SDK_DIR/bin" && '
      '(curl -fL --retry 3 -o /tmp/cmake.tar.gz "https://github.com/Kitware/CMake/releases/download/v\$CM_VER/cmake-\$CM_VER-linux-aarch64.tar.gz" || '
      'wget -qO /tmp/cmake.tar.gz "https://github.com/Kitware/CMake/releases/download/v\$CM_VER/cmake-\$CM_VER-linux-aarch64.tar.gz") && '
      'tar -xzf /tmp/cmake.tar.gz --strip-components=1 -C "/opt/cmake-\$CM_VER" && '
      'rm -f /tmp/cmake.tar.gz && '
      'ln -sf "/opt/cmake-\$CM_VER/bin/cmake" /usr/local/bin/cmake && '
      'ln -sf "/opt/cmake-\$CM_VER/bin/cmake" /usr/bin/cmake && '
      'printf "#!/bin/bash\\n/usr/local/bin/quantum-patch-ndk --fast 2>/dev/null || :\\nexec /opt/cmake-\$CM_VER/bin/cmake \\"\\\$@\\"\\n" > "/root/android-sdk/cmake/\$SDK_DIR/bin/cmake" && '
      'chmod +x "/root/android-sdk/cmake/\$SDK_DIR/bin/cmake" && '
      'ln -sf /usr/bin/ninja "/root/android-sdk/cmake/\$SDK_DIR/bin/ninja" && '
      'printf "Pkg.Desc = CMake \$CM_VER\\nPkg.Revision = \$CM_VER\\n" > "/root/android-sdk/cmake/\$SDK_DIR/source.properties" && '
      '(/usr/local/bin/quantum-patch-ndk 2>/dev/null || :) && '
      'echo "CMake \$CM_VER (ARM64 native) successfully configured"';
}

String _ndkArm64Command({
  required String versionDir,
  required String primaryUrl,
  String? fallbackUrl,
  required String aliasName,
}) {
  final qVersionDir = shellQuote(versionDir);
  final qPrimaryUrl = shellQuote(primaryUrl);
  final qFallbackUrl = fallbackUrl == null ? "''" : shellQuote(fallbackUrl);
  final qAliasName = shellQuote(aliasName);
  final fallbackDownloads = fallbackUrl == null
      ? ''
      : ' || curl -fL --retry 3 -o /tmp/ndk.tar.xz "\$NDK_URL2" || '
          'wget -qO /tmp/ndk.tar.xz "\$NDK_URL2"';
  return '${_aptPrefix}NDK_VER=$qVersionDir && NDK_ALIAS=$qAliasName && NDK_URL1=$qPrimaryUrl && NDK_URL2=$qFallbackUrl && '
      'apt-get install -y --no-install-recommends curl wget tar xz-utils ca-certificates && '
      'mkdir -p "/root/android-sdk/ndk/\$NDK_VER" && '
      'echo "Downloading Android NDK (\$NDK_VER ARM64 native)..." && '
      '(curl -fL --retry 3 -o /tmp/ndk.tar.xz "\$NDK_URL1" || '
      'wget -qO /tmp/ndk.tar.xz "\$NDK_URL1"$fallbackDownloads) && '
      'echo "Extracting NDK to /root/android-sdk/ndk/\$NDK_VER..." && '
      'tar -xf /tmp/ndk.tar.xz --strip-components=1 -C "/root/android-sdk/ndk/\$NDK_VER/" && '
      'rm -f /tmp/ndk.tar.xz && '
      '(if [ -d "/root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/linux-arm64" ]; then '
      'ln -sfn linux-arm64 "/root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/linux-x86_64" 2>/dev/null || :; '
      'ln -sfn linux-arm64 "/root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/linux-aarch64" 2>/dev/null || :; '
      'elif [ -d "/root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/linux-aarch64" ]; then '
      'ln -sfn linux-aarch64 "/root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/linux-x86_64" 2>/dev/null || :; '
      'ln -sfn linux-aarch64 "/root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/linux-arm64" 2>/dev/null || :; '
      'fi) && '
      'chmod +x "/root/android-sdk/ndk/\$NDK_VER/ndk-build" /root/android-sdk/ndk/\$NDK_VER/toolchains/llvm/prebuilt/*/bin/* 2>/dev/null || : ; '
      'ln -sfn "\$NDK_VER" "/root/android-sdk/ndk/\$NDK_ALIAS" 2>/dev/null || : ; '
      '(if [ "\$NDK_ALIAS" = "r28" ] || [ "\$NDK_ALIAS" = "r28b" ] || [ "\$NDK_VER" = "28.0.12433547" ] || [ "\$NDK_VER" = "28.2.13676358" ]; then '
      'ln -sfn "\$NDK_VER" "/root/android-sdk/ndk/28.2.13676358" 2>/dev/null || :; '
      'ln -sfn "\$NDK_VER" "/root/android-sdk/ndk/28.0.12433547" 2>/dev/null || :; '
      'ln -sfn "\$NDK_VER" "/root/android-sdk/ndk/r28" 2>/dev/null || :; '
      'ln -sfn "\$NDK_VER" "/root/android-sdk/ndk/r28b" 2>/dev/null || :; '
      'fi) && '
      '(if [ ! -f "/root/android-sdk/ndk/\$NDK_VER/source.properties" ]; then '
      'printf "Pkg.Desc = Android NDK\\nPkg.Revision = \$NDK_VER\\n" > "/root/android-sdk/ndk/\$NDK_VER/source.properties"; '
      'fi) && '
      'echo "Android NDK (\$NDK_VER ARM64) successfully installed!"';
}

String _releaseEngineArm64Command() {
  return '${_aptPrefix}mkdir -p /tmp/qemu_inst /usr/bin /usr/local/bin && '
      'echo "==> [Quantum IDE] Configuring Flutter Release Build Engine (Box64 + QEMU x86_64)..." && '
      '(which box64 >/dev/null 2>&1 || (apt-get update 2>/dev/null && apt-get install -y --no-install-recommends box64 2>/dev/null) || :) && '
      '(if [ -f /sdcard/qemu-x86_64-static ]; then '
      'echo "Found /sdcard/qemu-x86_64-static, copying to /usr/bin..." && '
      'cp -f /sdcard/qemu-x86_64-static /usr/bin/qemu-x86_64-static && '
      'chmod +x /usr/bin/qemu-x86_64-static; '
      'elif [ -f /sdcard/qemu.deb ]; then '
      'echo "Found /sdcard/qemu.deb, extracting to /usr/bin..." && '
      'dpkg -x /sdcard/qemu.deb /tmp/qemu_inst 2>/dev/null || true; '
      'cp -f /tmp/qemu_inst/usr/bin/qemu-x86_64-static /usr/bin/qemu-x86_64-static 2>/dev/null || true; '
      'chmod +x /usr/bin/qemu-x86_64-static; '
      'else '
      '(which box64 >/dev/null 2>&1 || which qemu-x86_64-static >/dev/null 2>&1 || apt-get install -y --no-install-recommends qemu-user-static 2>/dev/null || :); '
      'fi) && '
      'ln -sf /usr/bin/qemu-x86_64-static /usr/local/bin/qemu-x86_64-static 2>/dev/null || true && '
      'chmod +x /usr/bin/qemu-x86_64-static /usr/local/bin/qemu-x86_64-static 2>/dev/null || true && '
      'rm -rf /tmp/qemu_inst /tmp/qemu-x86_64-static && '
      'echo "Configuring x86_64 GLIBC runtime..." && '
      '(/usr/local/bin/quantum-heal-x64 2>/dev/null || true) && '
      '(/usr/local/bin/quantum-patch-ndk 2>/dev/null || true) && '
      '([ -x /root/setup-arm64.sh ] && /root/setup-arm64.sh --force 2>/dev/null || true) && '
      'mkdir -p ~/.gradle /root/.gradle && '
      '(grep -q "android.useAndroidX" ~/.gradle/gradle.properties 2>/dev/null || printf "\\nandroid.useAndroidX=true\\nandroid.enableJetifier=true\\n" >> ~/.gradle/gradle.properties) && '
      '(grep -q "android.useAndroidX" /root/.gradle/gradle.properties 2>/dev/null || printf "\\nandroid.useAndroidX=true\\nandroid.enableJetifier=true\\n" >> /root/.gradle/gradle.properties) && '
      'touch /root/.quantum_flutter_release_fix_installed ~/.quantum_flutter_release_fix_installed /root/.quantum_flutter_release_engine_installed ~/.quantum_flutter_release_engine_installed 2>/dev/null || : ; '
      '(command -v box64 >/dev/null 2>&1 || command -v qemu-x86_64-static >/dev/null 2>&1 || '
      '[ -x /usr/bin/qemu-x86_64-static ] || [ -x /usr/local/bin/qemu-x86_64-static ]) && '
      'echo "✓ Flutter Release APK Build Engine (Box64/QEMU) successfully configured!"';
}

String _sdkToolsArm64Command({bool includeAptPrefix = true}) {
  final prefix = includeAptPrefix ? _aptPrefix : '';
  return '${prefix}apt-get install -y --no-install-recommends curl wget unzip ca-certificates && '
      'mkdir -p /root/android-sdk/build-tools/36.0.0 /root/android-sdk/build-tools/35.0.1 /root/android-sdk/build-tools/35.0.0 /root/android-sdk/build-tools/34.0.0 /tmp/sdk_tools && '
      '(if [ ! -f /root/android-sdk/build-tools/34.0.0/core-lambda-stubs.jar ]; then '
      '($_sdkPrefix "build-tools;34.0.0" "platforms;android-34" || :); fi) && '
      'echo "Downloading Android SDK Build-Tools (ARM64 static)..." && '
      '(curl -fL --retry 3 -o /tmp/sdk-tools.zip "https://github.com/Lesorub361/quantum_ide/releases/download/v1.2.32/android-sdk-tools-static-aarch64.zip" || '
      'wget -qO /tmp/sdk-tools.zip "https://github.com/Lesorub361/quantum_ide/releases/download/v1.2.32/android-sdk-tools-static-aarch64.zip" || '
      'curl -fL --retry 3 -o /tmp/sdk-tools.zip "https://github.com/lzhiyong/android-sdk-tools/releases/download/36.0.0/android-sdk-tools-static-aarch64.zip" || '
      'wget -qO /tmp/sdk-tools.zip "https://github.com/lzhiyong/android-sdk-tools/releases/download/36.0.0/android-sdk-tools-static-aarch64.zip") && '
      'unzip -qo /tmp/sdk-tools.zip -d /tmp/sdk_tools && '
      'cp -rf /tmp/sdk_tools/build-tools/* /root/android-sdk/build-tools/36.0.0/ 2>/dev/null || true && '
      'cp -rf /tmp/sdk_tools/build-tools/* /root/android-sdk/build-tools/35.0.1/ 2>/dev/null || true && '
      'cp -rf /tmp/sdk_tools/build-tools/* /root/android-sdk/build-tools/35.0.0/ 2>/dev/null || true && '
      'cp -rf /tmp/sdk_tools/build-tools/* /root/android-sdk/build-tools/34.0.0/ 2>/dev/null || true && '
      '(if [ -d /root/android-sdk/build-tools/34.0.0/lib ]; then '
      'for ver in 35.0.0 35.0.1 36.0.0; do '
      'cp -rn /root/android-sdk/build-tools/34.0.0/* "/root/android-sdk/build-tools/\$ver/" 2>/dev/null || true; '
      'rm -f "/root/android-sdk/build-tools/\$ver/package.xml" 2>/dev/null || true; '
      'printf "Pkg.UserSrc=false\\nPkg.Revision=%s\\n" "\$ver" > "/root/android-sdk/build-tools/\$ver/source.properties"; '
      'done; fi) && '
      '(if [ -d /root/android-sdk/platforms/android-34 ]; then '
      'for api in 35 36; do '
      'if [ ! -f "/root/android-sdk/platforms/android-\$api/android.jar" ]; then '
      'mkdir -p "/root/android-sdk/platforms/android-\$api"; '
      'cp -rn /root/android-sdk/platforms/android-34/* "/root/android-sdk/platforms/android-\$api/" 2>/dev/null || true; '
      'rm -f "/root/android-sdk/platforms/android-\$api/package.xml" 2>/dev/null || true; '
      'sed -i "s/AndroidVersion.ApiLevel=34/AndroidVersion.ApiLevel=\$api/g" "/root/android-sdk/platforms/android-\$api/source.properties" 2>/dev/null || true; '
      'sed -i "s/ro.build.version.sdk=34/ro.build.version.sdk=\$api/g" "/root/android-sdk/platforms/android-\$api/build.prop" 2>/dev/null || true; '
      'fi; done; fi) && '
      'cp -f /tmp/sdk_tools/build-tools/aapt2 /usr/bin/aapt2 && '
      '(cp -f /tmp/sdk_tools/build-tools/aapt /usr/bin/aapt 2>/dev/null || true) && '
      'cp -f /tmp/sdk_tools/build-tools/zipalign /usr/bin/zipalign && '
      '(cp -f /tmp/sdk_tools/build-tools/aidl /usr/bin/aidl 2>/dev/null || true) && '
      '(cp -f /tmp/sdk_tools/platform-tools/adb /usr/bin/adb 2>/dev/null || true) && '
      '(cp -f /tmp/sdk_tools/platform-tools/fastboot /usr/bin/fastboot 2>/dev/null || true) && '
      'chmod +x /usr/bin/aapt2 /usr/bin/aapt /usr/bin/zipalign /usr/bin/aidl /usr/bin/adb /usr/bin/fastboot /root/android-sdk/build-tools/*/* 2>/dev/null || true && '
      'rm -rf /tmp/sdk-tools.zip /tmp/sdk_tools && '
      'if [ -x /usr/bin/aapt2 ] && [ -x /usr/bin/zipalign ]; then '
      'echo "Android SDK Build-Tools & Platform-Tools (ARM64 static) successfully installed!"; '
      'else '
      'echo "WARNING: aapt2/zipalign missing after static tools install; gradle builds may fail."; '
      'fi';
}

String _rustArm64Command() {
  return '${_aptPrefix}apt-get install -y --no-install-recommends curl build-essential ca-certificates && '
      '(which rustc >/dev/null 2>&1 || (curl --proto "=https" --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-host aarch64-unknown-linux-gnu)) && '
      'export PATH="\$HOME/.cargo/bin:\$PATH" && '
      'rustup target add aarch64-linux-android armv7-linux-androideabi 2>/dev/null || true && '
      'cargo --version && rustc --version && '
      'echo "Rust & Cargo ARM64 with Android targets successfully configured!"';
}

String _moldLinkerCommand() {
  return '${_aptPrefix}apt-get install -y --no-install-recommends mold clang lld ca-certificates && '
      '(ln -sf /usr/bin/mold /usr/local/bin/ld 2>/dev/null || true) && '
      'mold --version && '
      'echo "High-speed Mold linker (ARM64) successfully enabled!"';
}

final defaultPackages = [
  // ==========================================
  // LANGUAGES (ЯЗЫКИ ПРОГРАММИРОВАНИЯ)
  // ==========================================
  OptionalPackage(
    id: 'flutter',
    name: 'Flutter & Dart SDK (3.47.8 / 3.50.0)',
    version: '3.50.0 (Ubuntu 24.04) / 3.47.8',
    isPreinstalledInImage: true,
    description: 'Google\'s UI toolkit for building natively compiled Dart and Flutter applications. Automatically selects 3.50.0 on Ubuntu 24.04 (GLIBC 2.34+) or 3.47.8 on older rootfs.',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends git curl unzip xz-utils libglu1-mesa debianutils ca-certificates && TARGET_VER="3.47.8" && if grep -qa "GLIBC_2.34" /lib/aarch64-linux-gnu/libc.so.6 /usr/lib/aarch64-linux-gnu/libc.so.6 2>/dev/null; then TARGET_VER="3.50.0"; fi && git config --global --add safe.directory \'*\' 2>/dev/null || true && rm -f /root/flutter/.git/*.lock 2>/dev/null || true && if [ -d /root/flutter/.git ]; then cd /root/flutter && (git fetch --depth 1 origin tag \$TARGET_VER 2>/dev/null || git fetch --tags origin 2>/dev/null || true) && git checkout \$TARGET_VER -f && /root/flutter/bin/flutter precache --android; else rm -rf /root/flutter && git clone --depth 1 --branch \$TARGET_VER https://github.com/flutter/flutter.git /root/flutter && /root/flutter/bin/flutter precache --android; fi && ln -sf /root/flutter/bin/flutter /usr/local/bin/flutter 2>/dev/null || true && ln -sf /root/flutter/bin/dart /usr/local/bin/dart 2>/dev/null || true && (grep -q "/root/flutter/bin" /root/.bashrc 2>/dev/null || echo "export PATH=\\\$PATH:/root/flutter/bin" >> /root/.bashrc) && (grep -q "/root/flutter/bin" /root/.profile 2>/dev/null || echo "export PATH=\\\$PATH:/root/flutter/bin" >> /root/.profile) && (/bin/bash /root/setup-arm64.sh 2>/dev/null || true)',
    icon: LucideIcons.smartphone,
    category: 'Languages',
  ),
  OptionalPackage(
    id: 'nodejs',
    name: 'Node.js & npm (LTS)',
    version: '24 LTS',
    isPreinstalledInImage: true,
    description: 'Node.js 24 LTS and npm. CLI packages (dsh, language servers) install against this runtime.',
    command: '${_aptPrefix}$ensureNodeLtsShell NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && export PATH="\$NPM_BIN:\$PATH" && mkdir -p /usr/local/lib/nodejs && ln -sfn "\$NPM_BIN" /usr/local/lib/nodejs/bin && for b in "\$NPM_BIN"/*; do [ -e "\$b" ] && ln -sfn "\$b" "/usr/local/bin/\$(basename "\$b")"; done && echo "Node \$(node -v) npm \$(npm -v)"',
    icon: LucideIcons.globe,
    category: 'Languages',
  ),
  OptionalPackage(
    id: 'python',
    name: 'Python 3',
    version: '3.12',
    isPreinstalledInImage: true,
    description: 'General-purpose programming language (python3, pip, venv)',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends python3 python3-pip python3-venv python-is-python3',
    icon: LucideIcons.terminal,
    category: 'Languages',
  ),
  OptionalPackage(
    id: 'rust-arm64',
    name: 'Rust & Cargo (Android ARM64)',
    version: 'Latest Stable',
    description: 'Rust compiler, Cargo package manager, and rust-analyzer with Android cross-compilation targets',
    command: _rustArm64Command(),
    icon: LucideIcons.shield,
    category: 'Languages',
  ),
  OptionalPackage(
    id: 'build-essential',
    name: 'C++ Build Tools (GCC / Clang)',
    version: '13.x',
    description: 'GCC, G++, Make, and essential headers for C/C++ and native plugin compilation',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends build-essential pkg-config',
    icon: LucideIcons.hammer,
    category: 'Languages',
  ),
  OptionalPackage(
    id: 'go-lsp',
    name: 'Go & Gopls Language Server',
    version: 'Latest',
    description: 'Google Go compiler and official gopls language server for full Go language support',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends golang-go gopls 2>/dev/null || (apt-get install -y --no-install-recommends golang-go && go install golang.org/x/tools/gopls@latest && cp ~/go/bin/gopls /usr/local/bin/ 2>/dev/null || true)',
    icon: LucideIcons.send,
    category: 'Languages',
  ),

  // ==========================================
  // AI TOOLS (ИИ-АССИСТЕНТЫ)
  // ==========================================
  OptionalPackage(
    id: 'antigravity-cli',
    name: 'Antigravity CLI (agy)',
    version: '1.1.27',
    description: 'Official CLI tool for Google Antigravity AI models and autonomous agent orchestration',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends curl tar gzip ca-certificates && ARCH=\$(uname -m) && if [ "\$ARCH" = "aarch64" ] || [ "\$ARCH" = "arm64" ]; then URL="https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-arm/cli_linux_arm64.tar.gz"; else URL="https://storage.googleapis.com/antigravity-public/antigravity-cli/1.1.27-5211191891591168/linux-x64/cli_linux_x64.tar.gz"; fi && mkdir -p /tmp/agy_dl && curl -fL --retry 3 "\$URL" | tar -xz -C /tmp/agy_dl && mkdir -p /usr/local/bin && mv /tmp/agy_dl/antigravity /usr/local/bin/agy && ln -sf /usr/local/bin/agy /usr/local/bin/antigravity && chmod +x /usr/local/bin/agy && rm -rf /tmp/agy_dl && echo "Antigravity CLI installed successfully"',
    icon: LucideIcons.sparkles,
    category: 'AI Tools',
  ),
  OptionalPackage(
    id: 'claude-code',
    name: 'Claude Code CLI (claude)',
    version: 'Latest',
    description: 'Anthropic\'s autonomous coding assistant CLI with full terminal execution and file editing',
    command: '${_aptPrefix}$ensureNodeLtsShell (npm install -g @anthropic-ai/claude-code || sudo npm install -g @anthropic-ai/claude-code) && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (ln -sf "\$NPM_BIN/claude" /usr/local/bin/claude 2>/dev/null || ln -sf /usr/local/lib/nodejs/bin/claude /usr/local/bin/claude 2>/dev/null || true)',
    icon: LucideIcons.bot,
    category: 'AI Tools',
  ),
  OptionalPackage(
    id: 'deepseek-harness',
    name: 'DeepSeek Harness CLI (dsh)',
    version: 'latest (0.4.0-rc.1+)',
    description: 'DeepSeek autonomous agent runner — always installs latest from npm and upgrades Node.js to 24 LTS (>=24.22.3) automatically',
    command: '${_aptPrefix}$ensureNodeLtsShell npm install -g --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs @deepseek-ai/dsh@latest && NPM_BIN=\$(npm prefix -g)/bin && ln -sfn "\$NPM_BIN/dsh" /usr/local/bin/dsh && export PATH="\$NPM_BIN:\$PATH" && dsh --version',
    icon: LucideIcons.brain_circuit,
    category: 'AI Tools',
  ),

  // ==========================================
  // BUILD TOOLS & SDK (СБОРКА И SDK ANDROID)
  // ==========================================
  OptionalPackage(
    id: 'android-sdk',
    name: 'Android SDK & Java 17',
    version: 'API 34 + JDK 17',
    description: 'Essential base for Android builds (Java 17, cmdline-tools, platform-tools, Android 34)',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends openjdk-17-jdk-headless wget curl unzip debianutils libstdc++6 zlib1g ca-certificates && mkdir -p /root/android-sdk/cmdline-tools /tmp/cmdline-extracted && (wget -qO /tmp/sdk.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip || curl -fL --retry 3 -o /tmp/sdk.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip) && rm -rf /root/android-sdk/cmdline-tools/latest && unzip -qo /tmp/sdk.zip -d /tmp/cmdline-extracted && mkdir -p /root/android-sdk/cmdline-tools/latest && (if [ -d /tmp/cmdline-extracted/cmdline-tools ]; then cp -r /tmp/cmdline-extracted/cmdline-tools/* /root/android-sdk/cmdline-tools/latest/; else cp -r /tmp/cmdline-extracted/* /root/android-sdk/cmdline-tools/latest/; fi) && rm -rf /tmp/sdk.zip /tmp/cmdline-extracted && chmod +x /root/android-sdk/cmdline-tools/latest/bin/* 2>/dev/null || true && mkdir -p ~/.gradle /root/android-sdk/licenses && (grep -q "preferIPv4Stack" ~/.gradle/gradle.properties 2>/dev/null || echo "systemProp.java.net.preferIPv4Stack=true" >> ~/.gradle/gradle.properties) && (grep -q "org.gradle.java.home" ~/.gradle/gradle.properties 2>/dev/null || echo "org.gradle.java.home=/usr/lib/jvm/java-17-openjdk-arm64" >> ~/.gradle/gradle.properties) && printf "24333f8a63b6825ea9c5514f83c2829b004d1fee\\nd56f5187479451eabf01fb78af6dfcb131a6481e\\n2fa2d150aa0a1204d10e5ed57ab8369e7b50077c\\n" > /root/android-sdk/licenses/android-sdk-license && printf "84831b9409646a918e30573bab4c9c91346d8abd\\n" > /root/android-sdk/licenses/android-sdk-preview-license && printf "859f317696f67ef3d7f30a50a5560e7834b43903\\n" > /root/android-sdk/licenses/android-sdk-arm-dbt-license && printf "601085b94cd77f0b54ff86406957099ebe79c4d6\\n" > /root/android-sdk/licenses/android-googletv-license && printf "ceff83576aac4f7f37cb98fe189e9fb3c49d3b81\\n" > /root/android-sdk/licenses/android-googlexr-license && printf "33b6a2b64607f11b759f320ef9dff4ae5c47d97a\\n" > /root/android-sdk/licenses/google-gdk-license && printf "3a7848b1d7366ca5cfa0be477627644ca73f47e3\\n" > /root/android-sdk/licenses/microxr-sysimage-license && printf "e9acab5b5fbb560a72cfaecce8946896ff6aab9d\\n" > /root/android-sdk/licenses/mips-android-sysimage-license && export JAVA_HOME=\${JAVA_HOME:-\$(ls -d /usr/lib/jvm/java-17-openjdk-* /usr/lib/jvm/java-21-openjdk-* /usr/lib/jvm/java-*-openjdk-* 2>/dev/null | head -n 1)} && export PATH=\$JAVA_HOME/bin:/root/android-sdk/cmdline-tools/latest/bin:\$PATH && (yes 2>/dev/null | /root/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/root/android-sdk --licenses >/dev/null 2>&1 || true) && /root/android-sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/root/android-sdk "platform-tools" "build-tools;34.0.0" "platforms;android-34" && (${_sdkToolsArm64Command(includeAptPrefix: false)}) && ln -sf /root/android-sdk/cmdline-tools/latest/bin/sdkmanager /usr/local/bin/sdkmanager 2>/dev/null || true && ln -sf /root/android-sdk/platform-tools/adb /usr/local/bin/adb 2>/dev/null || true && (grep -q "ANDROID_HOME" /root/.bashrc 2>/dev/null || echo "export ANDROID_HOME=/root/android-sdk" >> /root/.bashrc) && (grep -q "ANDROID_HOME" /root/.profile 2>/dev/null || echo "export ANDROID_HOME=/root/android-sdk" >> /root/.profile) && (flutter config --android-sdk /root/android-sdk 2>/dev/null || true) && (flutter config --jdk-dir \$JAVA_HOME 2>/dev/null || true) && echo "Android SDK and Java installed successfully"',
    icon: LucideIcons.smartphone,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'android-sdk-tools-arm64',
    name: 'SDK Build-Tools Suite (ARM64)',
    version: '34/35/36 + AAPT2',
    description: 'Complete native ARM64 Android Build-Tools suite (34.0.0, 35.0.0, 35.0.1, 36.0.0), aapt2, aapt, zipalign, aidl, and ADB',
    command: _sdkToolsArm64Command(),
    icon: LucideIcons.wrench,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'openjdk-17',
    name: 'Java OpenJDK 17 (LTS)',
    version: '17 LTS',
    isPreinstalledInImage: true,
    description: 'Standard Java 17 JDK for Android/Flutter Gradle builds (pre-installed in Ubuntu 24.04 image; can be switched as default)',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends openjdk-17-jdk-headless && (update-java-alternatives -s \$(update-java-alternatives -l | grep "17" | awk \'{print \$1}\' | head -n 1) 2>/dev/null || true) && java -version',
    icon: LucideIcons.coffee,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'openjdk-21',
    name: 'Java OpenJDK 21 (LTS)',
    version: '21 LTS',
    description: 'Modern Java 21 JDK required for Android Gradle Plugin 8.5+, Gradle 8.10+, and modern Flutter builds',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends openjdk-21-jdk-headless && (update-java-alternatives -s \$(update-java-alternatives -l | grep "21" | awk \'{print \$1}\' | head -n 1) 2>/dev/null || true) && java -version',
    icon: LucideIcons.coffee,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'gradle-8.13',
    name: 'Gradle 8.13 & Build Accelerator',
    version: '8.13',
    description: 'Installs Gradle 8.13 distribution and pre-caches wrapper for fast offline/online APK builds',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends wget curl unzip openjdk-21-jdk-headless ca-certificates && mkdir -p /opt/gradle /root/.gradle/wrapper/dists && (wget -qO /tmp/gradle-8.13-bin.zip https://services.gradle.org/distributions/gradle-8.13-bin.zip || curl -fL --retry 3 -o /tmp/gradle-8.13-bin.zip https://services.gradle.org/distributions/gradle-8.13-bin.zip) && unzip -qo /tmp/gradle-8.13-bin.zip -d /opt/gradle && ln -sf /opt/gradle/gradle-8.13/bin/gradle /usr/local/bin/gradle && ln -sf /opt/gradle/gradle-8.13/bin/gradle /usr/bin/gradle && rm -f /tmp/gradle-8.13-bin.zip && gradle -v',
    icon: LucideIcons.gauge,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'apk-signing-tools',
    name: 'APK Signer, Zipalign & Bundletool',
    version: '1.17.2',
    description: 'Tools for signing release APKs, aligning binaries, and converting AAB App Bundles to universal APK',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends openjdk-21-jdk-headless apksigner zipalign aapt adb wget curl ca-certificates && (wget -qO /usr/local/bin/bundletool.jar https://github.com/google/bundletool/releases/download/1.17.2/bundletool-all-1.17.2.jar || curl -fL --retry 3 -o /usr/local/bin/bundletool.jar https://github.com/google/bundletool/releases/download/1.17.2/bundletool-all-1.17.2.jar) && printf \'#!/bin/sh\\nexec java -jar /usr/local/bin/bundletool.jar "\$@"\\n\' > /usr/local/bin/bundletool && chmod +x /usr/local/bin/bundletool && (if [ -f /usr/lib/android-sdk/build-tools/debian/apksigner.jar ]; then printf \'#!/bin/sh\\nexec java -jar /usr/lib/android-sdk/build-tools/debian/apksigner.jar "\$@"\\n\' > /usr/local/bin/apksigner && chmod +x /usr/local/bin/apksigner; elif [ -x /usr/bin/apksigner ]; then ln -sf /usr/bin/apksigner /usr/local/bin/apksigner; fi) && echo "APK Signing & Bundletool ready"',
    icon: LucideIcons.shield_check,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'build-fix',
    name: 'Build Environment Fix',
    version: 'v2.8 ARM64',
    description: 'Fixes AAPT2 daemon errors, repairs AAPT/zipalign binaries, blocks systemd in PRoot, cleans legacy VM flags, enables AndroidX/Jetifier, and applies NDK & IPv4 Gradle patches',
    command: '$_aptPrefix( if ! ( /usr/bin/aapt2 compile --help 2>&1 | grep -q -- \'--source-path\' ); then echo "Upgrading aapt2 to modern ARM64 binary with --source-path support..." && mkdir -p /tmp/aapt2_download && ( curl -fsSL --retry 3 "https://github.com/lzhiyong/android-sdk-tools/releases/download/35.0.2/android-sdk-tools-static-aarch64.zip" -o /tmp/aapt2_download/tools.zip || wget -qO /tmp/aapt2_download/tools.zip "https://github.com/lzhiyong/android-sdk-tools/releases/download/35.0.2/android-sdk-tools-static-aarch64.zip" || curl -fsSL --retry 3 "https://github.com/Lesorub361/quantum_ide/releases/download/v1.2.32/android-sdk-tools-static-aarch64.zip" -o /tmp/aapt2_download/tools.zip ) && unzip -qo /tmp/aapt2_download/tools.zip build-tools/aapt2 -d /tmp/aapt2_download && chmod +x /tmp/aapt2_download/build-tools/aapt2 && mv /tmp/aapt2_download/build-tools/aapt2 /usr/bin/aapt2 && rm -rf /tmp/aapt2_download && echo "aapt2 successfully upgraded."; fi ) && ( if (/usr/bin/aapt2 compile --help 2>&1 | grep -q -- \'--source-path\'); then find /root/android-sdk -name "aapt2" -exec cp -f /usr/bin/aapt2 {} \\; 2>/dev/null || true; find /root/.gradle -name "aapt2" -exec cp -f /usr/bin/aapt2 {} \\; 2>/dev/null || true; for bt in /root/android-sdk/build-tools/*; do if [ -d "\$bt" ]; then ln -sf /usr/bin/aapt2 "\$bt/aapt2" 2>/dev/null || true; fi; done; fi ) && mkdir -p ~/.gradle /root/.gradle && sed -i \'/extra-gen-snapshot-options/d\' ~/.gradle/gradle.properties /root/.gradle/gradle.properties 2>/dev/null || true && printf "systemProp.java.net.preferIPv4Stack=true\\nandroid.aapt2.daemon=false\\norg.gradle.daemon=false\\norg.gradle.parallel=false\\norg.gradle.workers.max=1\\nandroid.aapt2FromMaven=false\\nandroid.aapt2FromMavenOverride=/usr/bin/aapt2\\nandroid.useAndroidX=true\\nandroid.enableJetifier=true\\n" > ~/.gradle/gradle.properties && cp -f ~/.gradle/gradle.properties /root/.gradle/gradle.properties 2>/dev/null || true && chown -R root:root /root/projects 2>/dev/null || true && chmod -R 755 /root/projects 2>/dev/null || true && git config --global --add safe.directory \'*\' 2>/dev/null || true && (/usr/local/bin/quantum-heal-x64 2>/dev/null || true) && (/usr/local/bin/quantum-patch-ndk 2>/dev/null || true) && (apt-get update -o Acquire::Retries=1 >/dev/null 2>&1 || true) && (apt-get install -y --no-install-recommends zipalign adb apksigner clang lld cmake ninja-build pkg-config libstdc++6 zlib1g zlib1g-dev libncurses6 libtinfo6 libc++1 python3 python3-minimal libpython3-stdlib 2>/dev/null || true) && ([ -x /usr/lib/jvm/java-17-openjdk-arm64/bin/javac ] || [ -x /usr/lib/jvm/java-21-openjdk-arm64/bin/javac ] || apt-get install -y --no-install-recommends openjdk-17-jdk-headless 2>/dev/null || apt-get install -y --no-install-recommends openjdk-21-jdk-headless 2>/dev/null || true) && touch /root/.quantum_build_fix_installed ~/.quantum_build_fix_installed /root/.quantum_flutter_release_fix_installed ~/.quantum_flutter_release_fix_installed 2>/dev/null || true && echo "Fixed global build environment, C++ dependencies, Git directories, disabled AAPT2 daemon, upgraded aapt2 binary, and cleared Gradle cache"',
    icon: LucideIcons.wrench,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'flutter-release-engine',
    name: 'Flutter Release Build Engine (QEMU x86_64)',
    version: 'v2.0 ARM64',
    description: 'Enables Flutter Release APK builds on ARM64 by running gen_snapshot through QEMU x86_64 emulator and x64 GLIBC runtime. Prevents app.so missing errors.',
    command: _releaseEngineArm64Command(),
    icon: LucideIcons.rocket,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'cmake-3.31',
    name: 'CMake 3.31.0 & Ninja (ARM64 Native)',
    version: '3.31.0',
    description: 'Native ARM64 build tool for modern C++ and Android NDK',
    command: _cmakeArm64Command('3.31.0', '3.31.0'),
    icon: LucideIcons.package_open,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'ndk-r27b',
    name: 'NDK r27b (ARM64 LTS)',
    version: '27.0.12077973',
    description: 'Android Native Development Kit with ARM64 Clang/LLVM and ndk-build (Flutter Default)',
    command: _ndkArm64Command(
      versionDir: '27.0.12077973',
      aliasName: 'r27b',
      primaryUrl: 'https://github.com/Lesorub361/quantum_ide/releases/download/v1.2.32/android-ndk-r27-aarch64-linux-android.tar.xz',
      fallbackUrl: 'https://github.com/HomuHomu833/android-ndk-custom/releases/download/r27/android-ndk-r27-aarch64-linux-android.tar.xz',
    ),
    icon: LucideIcons.cpu,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'ndk-r28b',
    name: 'NDK r28b (28.2.13676358 LTS)',
    version: '28.2.13676358',
    description: 'Android Native Development Kit r28b with 16KB page alignment. Required by Speech-to-Text, Camera, and modern Flutter plugins.',
    command: _ndkArm64Command(
      versionDir: '28.2.13676358',
      aliasName: 'r28b',
      primaryUrl: 'https://github.com/HomuHomu833/android-ndk-custom/releases/download/r28/android-ndk-r28-aarch64-linux-android.tar.xz',
    ),
    icon: LucideIcons.cpu,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'mold-linker',
    name: 'Mold High-Speed Linker',
    version: '2.x ARM64',
    description: 'High-performance linker (up to 4x faster than LLD) for rapid C/C++ compilation on ARM',
    command: _moldLinkerCommand(),
    icon: LucideIcons.zap,
    category: 'Build Tools',
  ),
  OptionalPackage(
    id: 'desktop-build-tools',
    name: 'Linux Desktop (PC) Build Tools',
    description: 'Essential C++ libraries and tools (clang, cmake, ninja, GTK 3, libsecret) required to compile Flutter Desktop apps',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev liblzma-dev libepoxy-dev libjsoncpp-dev && (flutter config --enable-linux-desktop 2>/dev/null || true) && echo "Linux Desktop build tools installed and desktop enabled in Flutter"',
    icon: LucideIcons.monitor,
    category: 'Build Tools',
  ),

  // ==========================================
  // SDK PLATFORMS (ПЛАТФОРМЫ ANDROID)
  // ==========================================
  OptionalPackage(
    id: 'platform-android-36',
    name: 'Android SDK Platform 36',
    description: 'Android 16.0 API Level 36 (Latest Stable)',
    command: '$_sdkPrefix "platforms;android-36"',
    icon: LucideIcons.layers,
    category: 'SDK Platforms',
  ),
  OptionalPackage(
    id: 'platform-android-35',
    name: 'Android SDK Platform 35',
    description: 'Android 15.0 API Level 35',
    command: '$_sdkPrefix "platforms;android-35"',
    icon: LucideIcons.layers,
    category: 'SDK Platforms',
  ),
  OptionalPackage(
    id: 'platform-android-34',
    name: 'Android SDK Platform 34',
    description: 'Android 14.0 API Level 34 (Recommended)',
    command: '$_sdkPrefix "platforms;android-34"',
    icon: LucideIcons.layers,
    category: 'SDK Platforms',
  ),

  // ==========================================
  // IDE PLUGINS / LSP (ПЛАГИНЫ РЕДАКТОРА)
  // ==========================================
  OptionalPackage(
    id: 'typescript-lsp',
    name: 'JavaScript & TypeScript IDE Plugin',
    description: 'Provides autocomplete, hover, diagnostics, and code outline for JavaScript and TypeScript projects',
    command: '$_aptPrefix$ensureNodeLtsShell npm install -g typescript typescript-language-server && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (ln -sf "\$NPM_BIN/typescript-language-server" /usr/local/bin/typescript-language-server 2>/dev/null || ln -sf /usr/local/lib/nodejs/bin/typescript-language-server /usr/local/bin/typescript-language-server 2>/dev/null || true)',
    icon: LucideIcons.code,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'html-css-lsp',
    name: 'HTML & CSS IDE Plugin',
    description: 'Provides autocomplete, tags helper, and CSS validation for HTML and CSS files',
    command: '$_aptPrefix$ensureNodeLtsShell npm install -g vscode-langservers-extracted && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (for b in vscode-html-language-server vscode-css-language-server; do ln -sf "\$NPM_BIN/\$b" "/usr/local/bin/\$b" 2>/dev/null || ln -sf "/usr/local/lib/nodejs/bin/\$b" "/usr/local/bin/\$b" 2>/dev/null || true; done)',
    icon: LucideIcons.globe,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'yaml-json-lsp',
    name: 'YAML & JSON IDE Plugin',
    description: 'Provides autocomplete, validation, and schema support for configuration files (YAML, JSON, Pubspec)',
    command: '$_aptPrefix$ensureNodeLtsShell npm install -g yaml-language-server vscode-langservers-extracted && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (for b in yaml-language-server vscode-json-language-server; do ln -sf "\$NPM_BIN/\$b" "/usr/local/bin/\$b" 2>/dev/null || ln -sf "/usr/local/lib/nodejs/bin/\$b" "/usr/local/bin/\$b" 2>/dev/null || true; done)',
    icon: LucideIcons.file_text,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'markdown-lsp',
    name: 'Markdown IDE Plugin (Marksman)',
    description: 'Provides smart autocomplete, link tracking, wiki-link support, and formatting for Markdown documents',
    command: _aptPrefix + r'apt-get install -y --no-install-recommends curl wget ca-certificates && ARCH=$(uname -m) && if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then M_ARCH="arm64"; else M_ARCH="x64"; fi && ( wget -qO /usr/local/bin/marksman-bin "https://github.com/artempyanykh/marksman/releases/latest/download/marksman-linux-${M_ARCH}" || curl -fL --retry 3 -o /usr/local/bin/marksman-bin "https://github.com/artempyanykh/marksman/releases/latest/download/marksman-linux-${M_ARCH}" ) && chmod +x /usr/local/bin/marksman-bin && printf "#!/bin/sh\nexport DOTNET_GCHeapHardLimit=0x10000000\nexec /usr/local/bin/marksman-bin \"\$@\"\n" > /usr/local/bin/marksman && chmod +x /usr/local/bin/marksman && ln -sf /usr/local/bin/marksman /usr/bin/marksman 2>/dev/null || true',
    icon: LucideIcons.file_text,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'vue-lsp',
    name: 'Vue.js IDE Plugin',
    description: 'Provides Vue 3 autocomplete, formatting, diagnostics, and template checking (Volar language server)',
    command: '$_aptPrefix$ensureNodeLtsShell npm install -g @vue/language-server && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (ln -sf "\$NPM_BIN/vue-language-server" /usr/local/bin/vue-language-server 2>/dev/null || ln -sf /usr/local/lib/nodejs/bin/vue-language-server /usr/local/bin/vue-language-server 2>/dev/null || true)',
    icon: LucideIcons.layout_template,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'php-lsp',
    name: 'PHP IDE Plugin',
    description: 'Provides PHP autocomplete, signature help, code diagnostics, and formatting (Intelephense)',
    command: '$_aptPrefix$ensureNodeLtsShell npm install -g intelephense && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (ln -sf "\$NPM_BIN/intelephense" /usr/local/bin/intelephense 2>/dev/null || ln -sf /usr/local/lib/nodejs/bin/intelephense /usr/local/bin/intelephense 2>/dev/null || true)',
    icon: LucideIcons.server,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'python-lsp',
    name: 'Python IDE Plugin',
    description: 'Provides type checking, auto-imports, autocompletions, and diagnostics for Python projects (Pyright)',
    command: '$_aptPrefix$ensureNodeLtsShell npm install -g pyright && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (for b in pyright pyright-langserver; do ln -sf "\$NPM_BIN/\$b" "/usr/local/bin/\$b" 2>/dev/null || ln -sf "/usr/local/lib/nodejs/bin/\$b" "/usr/local/bin/\$b" 2>/dev/null || true; done)',
    icon: LucideIcons.terminal,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'clangd-lsp',
    name: 'C/C++ Language Server (Clangd)',
    description: 'Provides fast autocompletion, compile errors, goto definition, and refactoring for C and C++',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends clangd clang-tools',
    icon: LucideIcons.cpu,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'java-lsp',
    name: 'Java Language Server (JDTLS)',
    description: 'Eclipse JDT Language Server for Java code completion, errors, and analysis',
    command: _aptPrefix + r'apt-get install -y --no-install-recommends openjdk-21-jdk-headless wget curl unzip tar ca-certificates && mkdir -p /usr/share/jdtls && (curl -fL --retry 3 -o /tmp/jdtls.tar.gz https://download.eclipse.org/jdtls/snapshots/jdt-language-server-latest.tar.gz || wget -qO /tmp/jdtls.tar.gz https://download.eclipse.org/jdtls/snapshots/jdt-language-server-latest.tar.gz) && tar -xzf /tmp/jdtls.tar.gz -C /usr/share/jdtls && rm -f /tmp/jdtls.tar.gz && printf "#!/bin/sh\nLAUNCHER_JAR=\$(ls /usr/share/jdtls/plugins/org.eclipse.equinox.launcher_*.jar | head -n 1)\nexec java -jar \$LAUNCHER_JAR -configuration /usr/share/jdtls/config_linux -data /root/.jdtls-workspace \"\$@\"\n" > /usr/local/bin/jdtls && chmod +x /usr/local/bin/jdtls && ln -sf /usr/local/bin/jdtls /usr/bin/jdtls 2>/dev/null || true',
    icon: LucideIcons.coffee,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'kotlin-lsp',
    name: 'Kotlin Language Server',
    description: 'Kotlin Language Server for code autocompletion, diagnostics, and hover information',
    command: _aptPrefix + r'apt-get install -y --no-install-recommends openjdk-21-jdk-headless wget curl unzip ca-certificates && mkdir -p /usr/share/kotlin-language-server && (wget -qO /tmp/ktls.zip https://github.com/fwcd/kotlin-language-server/releases/latest/download/server.zip || curl -fL --retry 3 -o /tmp/ktls.zip https://github.com/fwcd/kotlin-language-server/releases/latest/download/server.zip) && unzip -qo /tmp/ktls.zip -d /usr/share/kotlin-language-server && rm -f /tmp/ktls.zip && chmod +x /usr/share/kotlin-language-server/server/bin/kotlin-language-server 2>/dev/null || true && ln -sf /usr/share/kotlin-language-server/server/bin/kotlin-language-server /usr/local/bin/kotlin-language-server 2>/dev/null || true && ln -sf /usr/share/kotlin-language-server/server/bin/kotlin-language-server /usr/bin/kotlin-language-server 2>/dev/null || true',
    icon: LucideIcons.file_code,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'xml-lsp',
    name: 'XML Language Server (LemMinX)',
    description: 'Red Hat LemMinX XML language server for XML/Android-layout completion, diagnostics, and hover (native binary, no Java needed)',
    command: _aptPrefix + r'apt-get install -y --no-install-recommends wget curl unzip ca-certificates && mkdir -p /usr/share/lemminx && ARCH=$(uname -m) && case "$ARCH" in aarch64|arm64) BIN=lemminx-linux-aarch_64.zip;; *) BIN=lemminx-linux-x86_64.zip;; esac && (curl -fL --retry 3 -o /tmp/lemminx.zip https://github.com/redhat-developer/vscode-xml/releases/latest/download/$BIN || curl -fL --retry 3 -o /tmp/lemminx.zip https://github.com/redhat-developer/vscode-xml/releases/latest/download/lemminx-linux.zip || wget -qO /tmp/lemminx.zip https://github.com/redhat-developer/vscode-xml/releases/latest/download/$BIN) && unzip -qo /tmp/lemminx.zip -d /usr/share/lemminx && rm -f /tmp/lemminx.zip && find /usr/share/lemminx -name "lemminx*" -type f -exec chmod +x {} \; && ln -sf $(find /usr/share/lemminx -name "lemminx*" -type f | head -n 1) /usr/local/bin/lemminx 2>/dev/null || true',
    icon: LucideIcons.file_code_corner,
    category: 'IDE Plugins',
  ),

  // ==========================================
  // TOOLS & UTILITIES (ИНСТРУМЕНТЫ И УТИЛИТЫ)
  // ==========================================
  OptionalPackage(
    id: 'git',
    name: 'Git',
    version: '2.43+',
    description: 'Distributed version control system',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends git ca-certificates',
    icon: LucideIcons.git_branch,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'git-lfs',
    name: 'Git LFS (Large File Storage)',
    version: '3.5+',
    description: 'Git extension for versioning large assets, APKs, and AI model weights',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends git git-lfs ca-certificates && git lfs install',
    icon: LucideIcons.hard_drive_download,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'gh-cli',
    name: 'GitHub CLI (gh)',
    description: 'Official command-line tool for GitHub issues, pull requests, and repository cloning',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends curl ca-certificates && (apt-get install -y --no-install-recommends gh 2>/dev/null || (mkdir -p /usr/share/keyrings /etc/apt/sources.list.d && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg && chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg && echo "deb [arch=\$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null && apt-get update && apt-get install -y --no-install-recommends gh))',
    icon: LucideIcons.git_pull_request,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'ripgrep',
    name: 'Ripgrep (rg)',
    description: 'Ultra-fast recursive search utility for instant workspace symbol and text search',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends ripgrep',
    icon: LucideIcons.search,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'bun',
    name: 'Bun (Fast JS/TS Runtime)',
    description: 'Incredibly fast all-in-one JavaScript and TypeScript runtime, bundler, and package manager',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends curl unzip ca-certificates && (curl -fsSL https://bun.sh/install | bash) && (ln -sf /root/.bun/bin/bun /usr/local/bin/bun 2>/dev/null || true)',
    icon: LucideIcons.flame,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'pnpm',
    name: 'pnpm (Fast Package Manager)',
    description: 'Fast, disk space efficient package manager for modern web projects',
    command: '${_aptPrefix}$ensureNodeLtsShell (npm install -g pnpm@9 --ignore-scripts || npm install -g pnpm --ignore-scripts) && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && (ln -sf "\$NPM_BIN/pnpm" /usr/local/bin/pnpm 2>/dev/null || ln -sf /usr/local/lib/nodejs/bin/pnpm /usr/local/bin/pnpm 2>/dev/null || true)',
    icon: LucideIcons.package,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'uv',
    name: 'uv (Fast Python Toolchain)',
    description: 'Extremely fast Python package installer and resolver written in Rust',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends curl ca-certificates && (curl -LsSf https://astral.sh/uv/install.sh | sh) && (ln -sf /root/.cargo/bin/uv /usr/local/bin/uv 2>/dev/null || ln -sf /root/.local/bin/uv /usr/local/bin/uv 2>/dev/null || true)',
    icon: LucideIcons.zap,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'protobuf-compiler',
    name: 'Protobuf & gRPC Compiler (protoc)',
    version: '3.21+',
    description: 'Protocol Buffers compiler and headers for gRPC and binary serialization builds',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends protobuf-compiler libprotobuf-dev',
    icon: LucideIcons.binary,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'sqlite-dev',
    name: 'SQLite3, OpenSSL & FFI Dev Libraries',
    version: '3.45+',
    description: 'Native headers and libraries (libsqlite3-dev, libssl-dev, libffi-dev) for Drift, SQLite, and FFI builds',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends sqlite3 libsqlite3-dev libssl-dev libffi-dev',
    icon: LucideIcons.database,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'llama-cpp-cluster',
    name: 'llama.cpp Server + RPC Cluster',
    version: 'latest (RPC + Vulkan)',
    description:
        'Builds llama-server and ggml-rpc-server (rpc-server) with GGML_RPC=ON for Linux & Android local coding/vision AI and distributed multi-phone clusters',
    command:
        'command -v llama-server >/dev/null 2>&1 && (command -v rpc-server >/dev/null 2>&1 || command -v ggml-rpc-server >/dev/null 2>&1) && echo "llama-server + rpc-server already installed" || ('
        '${_aptPrefix}apt-get install -y --no-install-recommends git cmake ninja-build clang g++ pkg-config libcurl4-openssl-dev && '
        '(apt-get install -y --no-install-recommends glslc glslang-tools 2>/dev/null || true) && '
        'rm -rf /tmp/llama.cpp && git clone --depth 1 https://github.com/ggml-org/llama.cpp.git /tmp/llama.cpp && '
        'cd /tmp/llama.cpp && '
        'RPC_TARGET=rpc-server; if grep -q "ggml-rpc-server" tools/rpc/CMakeLists.txt 2>/dev/null; then RPC_TARGET=ggml-rpc-server; fi; '
        'VULKAN_FLAG=""; if (pkg-config --exists vulkan 2>/dev/null || [ -f /usr/include/vulkan/vulkan.h ]) && (command -v glslc >/dev/null 2>&1 || command -v glslangValidator >/dev/null 2>&1); then VULKAN_FLAG="-DGGML_VULKAN=ON"; fi; '
        '(cmake -B build -GNinja -DCMAKE_BUILD_TYPE=Release -DGGML_RPC=ON -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=ON \$VULKAN_FLAG || '
        '(rm -rf build && cmake -B build -GNinja -DCMAKE_BUILD_TYPE=Release -DGGML_RPC=ON -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=ON -DGGML_VULKAN=OFF)) && '
        'cmake --build build --target llama-server \$RPC_TARGET -j\$(nproc 2>/dev/null || echo 4) && '
        'mkdir -p /usr/local/bin /usr/local/lib && '
        'cp -f build/bin/llama-server /usr/local/bin/llama-server && '
        'cp -f build/bin/\$RPC_TARGET /usr/local/bin/\$RPC_TARGET && '
        'ln -sf /usr/local/bin/\$RPC_TARGET /usr/local/bin/rpc-server && '
        'ln -sf /usr/local/bin/\$RPC_TARGET /usr/local/bin/ggml-rpc-server && '
        'chmod +x /usr/local/bin/llama-server /usr/local/bin/\$RPC_TARGET && '
        '(find build -name "lib*.so*" -exec cp -a {} /usr/local/lib/ \\; 2>/dev/null || true) && '
        '(ldconfig 2>/dev/null || true) && '
        'rm -rf /tmp/llama.cpp && '
        'test -x /usr/local/bin/llama-server && test -x /usr/local/bin/rpc-server && '
        'echo "llama-server & \$RPC_TARGET ready!"'
        ')',
    icon: LucideIcons.cpu,
    category: 'AI Tools',
  ),
  OptionalPackage(
    id: 'box64-emulator',
    name: 'Box64 (x86_64 Emulator)',
    version: '0.4.5',
    description: 'Enables running x86_64 Linux executables with full Vulkan 1.4 and OpenGL hardware acceleration on ARM64 Android',
    command: 'which box64 >/dev/null 2>&1 || (${_aptPrefix}apt-get install -y --no-install-recommends python3 python3-minimal libpython3-stdlib git cmake ninja-build clang libvulkan-dev libvulkan1 && rm -rf /tmp/box64 && git clone --depth 1 https://github.com/ptitSeb/box64.git /tmp/box64 && cd /tmp/box64 && mkdir build && cd build && cmake .. -DARM_DYNAREC=ON -DCMAKE_BUILD_TYPE=Release -GNinja && ninja -j2 && ninja install && rm -rf /tmp/box64) || (${aptProotGuardShell}apt-get install -y --no-install-recommends qemu-user-static 2>/dev/null && ln -sf /usr/bin/qemu-x86_64-static /usr/local/bin/box64 2>/dev/null || true); box64 -v 2>/dev/null || which qemu-x86_64-static 2>/dev/null || echo "Emulator installed"',
    icon: LucideIcons.cpu,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'vulkan-graphics',
    name: 'Vulkan 3D & Mesa Turnip Drivers',
    version: '1.4.304',
    description: 'Hardware GPU 3D acceleration for ARM64 Android. Installs Vulkan loader, tools, Turnip Adreno drivers, and Zink',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends vulkan-tools libvulkan1 libvulkan-dev mesa-vulkan-drivers libgl1-mesa-dri && (if [ -f /system/lib64/libvulkan.so ]; then mkdir -p /usr/lib/aarch64-linux-gnu && ln -sf /system/lib64/libvulkan.so /usr/lib/aarch64-linux-gnu/libvulkan.so.1 2>/dev/null || true; fi) && vulkaninfo --summary 2>/dev/null || echo "Vulkan 3D graphics stack ready"',
    icon: LucideIcons.zap,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'build-clean',
    name: 'Clean & Repair Build',
    version: 'Utility',
    description: 'Runs flutter clean, removes gradle caches, and resets build state',
    command: 'rm -rf ~/.gradle/caches && rm -rf build && if [ -f pubspec.yaml ]; then flutter clean; echo "Project and Global caches cleaned"; else echo "Global Gradle caches cleared. (Note: Run inside project folder to clean flutter specific files)"; fi',
    icon: LucideIcons.refresh_ccw,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'quantum-ide-update',
    name: 'Quantum IDE: Автообновление & Лекарь SDK',
    version: '1.2.86',
    description: 'Пакет в 1 клик: обновляет Quantum IDE с GitHub, автоматически лечит зависимости и проверяет среду разработки',
    command: 'curl -fsSL https://raw.githubusercontent.com/Lesorub361/quantum_ide/main/scripts/quantum-update.sh | bash',
    icon: LucideIcons.sparkles,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'cli-essentials',
    name: 'CLI Essentials (jq, fd, fzf, bat, tree, tmux, htop)',
    version: 'Latest',
    description: 'Lightweight terminal utilities for JSON parsing, fast file search, fuzzy finding, syntax preview, and persistent sessions',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends jq fd-find fzf bat tree tmux htop && ln -sf "\$(command -v fdfind 2>/dev/null || echo /usr/bin/fdfind)" /usr/local/bin/fd 2>/dev/null || true && ln -sf "\$(command -v batcat 2>/dev/null || echo /usr/bin/batcat)" /usr/local/bin/bat 2>/dev/null || true && jq --version && tmux -V',
    icon: LucideIcons.terminal,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'openssh-rsync',
    name: 'OpenSSH Client & rsync',
    version: 'Latest',
    description: 'Connect to remote PCs or VPS servers via SSH, forward ports, and sync projects cleanly with rsync',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends openssh-client rsync && ssh -V 2>&1 || true && rsync --version | head -n 1',
    icon: LucideIcons.globe,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'cloudflared',
    name: 'Cloudflare Tunnel (cloudflared)',
    version: 'Latest',
    description: 'Instant public HTTPS tunnel to expose localhost dev servers, webhooks, or LocalOpenAiServer from your phone',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends curl ca-certificates && ARCH=\$(uname -m) && if [ "\$ARCH" = "aarch64" ] || [ "\$ARCH" = "arm64" ]; then CF_ARCH="arm64"; else CF_ARCH="amd64"; fi && curl -fL --retry 3 "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-\${CF_ARCH}" -o /usr/local/bin/cloudflared && chmod +x /usr/local/bin/cloudflared && cloudflared --version',
    icon: LucideIcons.globe,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'biome',
    name: 'Biome (JS/TS Linter & Formatter)',
    version: 'Latest',
    description: 'Ultra-fast Rust-based formatter and linter for JavaScript, TypeScript, JSON, and CSS (replaces ESLint/Prettier)',
    command: '${_aptPrefix}$ensureNodeLtsShell (npm install -g @biomejs/biome || sudo npm install -g @biomejs/biome) && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && ln -sfn "\$NPM_BIN/biome" /usr/local/bin/biome 2>/dev/null || true && biome --version',
    icon: LucideIcons.zap,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'ruff',
    name: 'Ruff (Python Linter & Formatter)',
    version: 'Latest',
    description: 'Blazing-fast Rust-based Python linter and formatter — ideal for ARM64 phones',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends python3-pip && (pip3 install --break-system-packages -U ruff || pip3 install -U ruff) && ruff --version',
    icon: LucideIcons.zap,
    category: 'IDE Plugins',
  ),
  OptionalPackage(
    id: 'ffmpeg-imagemagick',
    name: 'FFmpeg & ImageMagick',
    version: 'Latest',
    description: 'Convert, resize, compress images, icons, sprites, audio, and video assets locally from terminal or AI agent',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends ffmpeg imagemagick && ffmpeg -version | head -n 1 && (magick -version 2>/dev/null || convert -version 2>/dev/null) | head -n 1',
    icon: LucideIcons.wrench,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'postgres-redis-cli',
    name: 'PostgreSQL (psql) & Redis CLI',
    version: 'Latest',
    description: 'CLI clients for connecting to Supabase, Neon, PostgreSQL, and Redis databases directly from your phone',
    command: '${_aptPrefix}apt-get install -y --no-install-recommends postgresql-client redis-tools && psql --version && redis-cli --version',
    icon: LucideIcons.cpu,
    category: 'Tools',
  ),
  OptionalPackage(
    id: 'gemini-cli',
    name: 'Google Gemini CLI (gemini)',
    version: 'Latest',
    description: 'Optional separate agent (distinct from agy): uses GEMINI_API_KEY or a standalone Google login with its own daily free quota',
    command: '${_aptPrefix}$ensureNodeLtsShell (npm install -g @google/gemini-cli || sudo npm install -g @google/gemini-cli) && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && ln -sfn "\$NPM_BIN/gemini" /usr/local/bin/gemini 2>/dev/null || true && gemini --version',
    icon: LucideIcons.sparkles,
    category: 'AI Tools',
  ),
  OptionalPackage(
    id: 'opencode-ai',
    name: 'OpenCode CLI (opencode)',
    version: 'Latest',
    description: 'Open-source multi-provider coding agent with JSON streaming and local/API model support',
    command: '${_aptPrefix}$ensureNodeLtsShell (npm install -g opencode-ai || sudo npm install -g opencode-ai) && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && ln -sfn "\$NPM_BIN/opencode" /usr/local/bin/opencode 2>/dev/null || true; if [ ! -e /usr/local/bin/opencode ] || [ ! -x /usr/local/bin/opencode ]; then _oc_real=\$(find /usr/lib/node_modules/opencode-ai/node_modules /usr/local/lib/node_modules/opencode-ai/node_modules "\$(npm prefix -g 2>/dev/null)/lib/node_modules/opencode-ai/node_modules" -maxdepth 3 -type f \\( -name opencode -o -name \'.l2s.opencode*\' \\) -size +10M 2>/dev/null | head -n 1); if [ -n "\$_oc_real" ]; then chmod +x "\$_oc_real" 2>/dev/null || true; ln -sfn "\$_oc_real" /usr/local/bin/opencode 2>/dev/null || true; hash -r; fi; fi && opencode --version',
    icon: LucideIcons.code,
    category: 'AI Tools',
  ),
  OptionalPackage(
    id: 'codex-cli',
    name: 'OpenAI Codex CLI (codex)',
    version: 'Latest',
    description: 'OpenAI autonomous terminal coding agent powered by ChatGPT account or OpenAI API key',
    command: '${_aptPrefix}$ensureNodeLtsShell (npm install -g @openai/codex || sudo npm install -g @openai/codex) && NPM_BIN=\$(npm prefix -g 2>/dev/null)/bin && ln -sfn "\$NPM_BIN/codex" /usr/local/bin/codex 2>/dev/null || true && codex --version',
    icon: LucideIcons.terminal,
    category: 'AI Tools',
  ),
];
