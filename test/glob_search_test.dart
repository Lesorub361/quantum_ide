import 'package:flutter_test/flutter_test.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_agentic_tools.dart';

void main() {
  group('RoxumAgenticTools.globPatternToRegExp', () {
    test('**/*.dart matches files at zero depth and any depth', () {
      final regex = RoxumAgenticTools.globPatternToRegExp('**/*.dart');

      expect(regex.hasMatch('main.dart'), isTrue);
      expect(regex.hasMatch('test.dart'), isTrue);
      expect(regex.hasMatch('lib/main.dart'), isTrue);
      expect(regex.hasMatch('lib/features/app.dart'), isTrue);
      expect(regex.hasMatch('a/b/c/d/file.dart'), isTrue);
      expect(regex.hasMatch('lib/main.dart.bak'), isFalse);
    });

    test('lib/**/*.dart matches only under lib/, at any depth', () {
      final regex = RoxumAgenticTools.globPatternToRegExp('lib/**/*.dart');

      expect(regex.hasMatch('lib/main.dart'), isTrue);
      expect(regex.hasMatch('lib/features/app.dart'), isTrue);
      expect(regex.hasMatch('main.dart'), isFalse);
      expect(regex.hasMatch('test/widget_test.dart'), isFalse);
    });

    test('*.dart matches only files in the current directory', () {
      final regex = RoxumAgenticTools.globPatternToRegExp('*.dart');

      expect(regex.hasMatch('main.dart'), isTrue);
      expect(regex.hasMatch('test.dart'), isTrue);
      expect(regex.hasMatch('lib/main.dart'), isFalse);
      expect(regex.hasMatch('lib/features/app.dart'), isFalse);
    });

    test('** alone matches any path', () {
      final regex = RoxumAgenticTools.globPatternToRegExp('**');

      expect(regex.hasMatch(''), isTrue);
      expect(regex.hasMatch('file.txt'), isTrue);
      expect(regex.hasMatch('a/b/c.txt'), isTrue);
    });

    test('a/**/b matches zero or more directories between a and b', () {
      final regex = RoxumAgenticTools.globPatternToRegExp('a/**/b');

      expect(regex.hasMatch('a/b'), isTrue);
      expect(regex.hasMatch('a/x/b'), isTrue);
      expect(regex.hasMatch('a/x/y/b'), isTrue);
      expect(regex.hasMatch('a/c'), isFalse);
    });
  });
}
