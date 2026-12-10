import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/models/optional_package.dart';

void main() {
  group('PRoot APT guard & package catalog invariants (Issue #2)', () {
    test('aptProotPrefix pins systemd out and disables Recommends before dpkg/apt -f', () {
      expect(aptProotGuardShell, contains('APT::Install-Recommends'));
      expect(aptProotGuardShell, contains('APT::Install-Suggests'));
      expect(aptProotGuardShell, contains('Pin: version *'));
      expect(aptProotGuardShell, contains('Pin-Priority: -1'));

      for (final pkg in const [
        'systemd',
        'systemd-sysv',
        'systemd-resolved',
        'systemd-timesyncd',
        'systemd-udev',
        'udev',
        'networkd-dispatcher',
      ]) {
        expect(aptProotGuardShell, contains(pkg));
      }

      final guardIdx = aptProotPrefix.indexOf('quantum-no-systemd');
      final dpkgConfigIdx = aptProotPrefix.indexOf('dpkg --configure -a');
      final aptFixIdx = aptProotPrefix.indexOf('apt-get install -f');
      final markerIdx = aptProotPrefix.indexOf(aptPrefixEndMarker);

      expect(guardIdx, greaterThanOrEqualTo(0));
      expect(dpkgConfigIdx, greaterThan(guardIdx));
      expect(aptFixIdx, greaterThan(guardIdx));
      expect(aptProotPrefix.endsWith(aptPrefixEndMarker), isTrue);
      expect(markerIdx, greaterThan(aptFixIdx));
    });

    test('every package uses --no-install-recommends and headless JDKs', () {
      final guiJdkRegex = RegExp(r'\bopenjdk-(?:17|21)-jdk(?![-\w])');
      final aptInstallRegex = RegExp(r'\bapt(?:-get)?\s+install\b[^\n;&|)]*');

      for (final pkg in defaultPackages) {
        expect(
          guiJdkRegex.hasMatch(pkg.command),
          isFalse,
          reason: 'Package "${pkg.id}" must use headless OpenJDK, not GUI JDK',
        );

        for (final match in aptInstallRegex.allMatches(pkg.command)) {
          final segment = match.group(0)!;
          expect(
            segment.contains('--no-install-recommends'),
            isTrue,
            reason:
                'Package "${pkg.id}" has apt install without --no-install-recommends: $segment',
          );
        }
      }
    });

    test('stripProotAptPrefix removes all PRoot systemd/dpkg guards for Desktop Linux', () {
      for (final pkg in defaultPackages) {
        final stripped = stripProotAptPrefix(pkg.command);
        expect(
          stripped,
          isNot(contains('quantum-no-systemd')),
          reason: 'Package "${pkg.id}" leaked quantum-no-systemd after strip',
        );
        expect(
          stripped,
          isNot(contains('99quantum-proot')),
          reason: 'Package "${pkg.id}" leaked 99quantum-proot after strip',
        );
        expect(
          stripped,
          isNot(contains('dpkg --remove --force-all systemd')),
          reason: 'Package "${pkg.id}" leaked dpkg --remove systemd after strip',
        );
        expect(
          stripped,
          isNot(contains(aptPrefixEndMarker)),
          reason: 'Package "${pkg.id}" leaked aptPrefixEndMarker after strip',
        );
      }
    });
  });
}
