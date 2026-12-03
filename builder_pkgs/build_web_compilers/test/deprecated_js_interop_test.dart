// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:build/build.dart';
import 'package:build_web_compilers/src/build_modules/module_library.dart';
import 'package:build_web_compilers/src/build_modules/platform.dart';
import 'package:build_web_compilers/src/common.dart';
import 'package:build_web_compilers/src/dart2js_bootstrap.dart';
import 'package:build_web_compilers/src/platforms.dart';
import 'package:logging/logging.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';

import '../bin/fes_manager.dart';

void main() {
  group('parseDeprecatedJsInteropArg', () {
    test('parses both forms', () {
      expect(parseDeprecatedJsInteropArg('--deprecated-js-interop'), isTrue);
      expect(
        parseDeprecatedJsInteropArg('--no-deprecated-js-interop'),
        isFalse,
      );
    });

    test('returns null for non-matching arguments', () {
      expect(parseDeprecatedJsInteropArg('-O4'), isNull);
      expect(
        parseDeprecatedJsInteropArg('--deprecated-js-interop=false'),
        isNull,
      );
      expect(parseDeprecatedJsInteropArg(''), isNull);
    });
  });

  group('parseFesManagerOptionalArgs', () {
    test('parses environment defines and deprecated-js-interop', () {
      final parsed = parseFesManagerOptionalArgs([
        '-DFOO=bar',
        '--no-deprecated-js-interop',
        '-DBAZ=qux=extra',
      ]);
      expect(parsed.environment, {'FOO': 'bar', 'BAZ': 'qux=extra'});
      expect(parsed.deprecatedJsInterop, isFalse);
    });

    test('parses --deprecated-js-interop', () {
      final parsed = parseFesManagerOptionalArgs(['--deprecated-js-interop']);
      expect(parsed.deprecatedJsInterop, isTrue);
      expect(parsed.environment, isEmpty);
    });

    test('defaults to null when omitted', () {
      final parsed = parseFesManagerOptionalArgs(['-DFOO=bar']);
      expect(parsed.deprecatedJsInterop, isNull);
      expect(parsed.environment, {'FOO': 'bar'});
    });
  });

  test('deprecatedJsInteropArg returns exactly one form of the flag', () {
    expect(deprecatedJsInteropArg(true), '--deprecated-js-interop');
    expect(deprecatedJsInteropArg(false), '--no-deprecated-js-interop');
  });

  group('readDeprecatedJsInteropOption', () {
    test('is null when not configured', () {
      expect(readDeprecatedJsInteropOption(const BuilderOptions({})), isNull);
    });

    test('reads true and false', () {
      for (final value in [true, false]) {
        expect(
          readDeprecatedJsInteropOption(
            BuilderOptions({deprecatedJsInteropOption: value}),
          ),
          value,
        );
      }
    });
  });

  test('isDeprecatedJsInteropArg matches both forms only', () {
    expect(isDeprecatedJsInteropArg('--deprecated-js-interop'), isTrue);
    expect(isDeprecatedJsInteropArg('--no-deprecated-js-interop'), isTrue);
    expect(isDeprecatedJsInteropArg('--deprecated-js-interop=false'), isFalse);
    expect(isDeprecatedJsInteropArg('-O4'), isFalse);
  });

  group('parseSdkVersion', () {
    test('parses the leading version', () {
      expect(
        parseSdkVersion('3.14.0 (stable) (Tue Nov 1 00:00:00 2026)'),
        Version(3, 14, 0),
      );
      expect(
        parseSdkVersion('3.14.0-286.0.dev (dev) on "linux_x64"'),
        Version.parse('3.14.0-286.0.dev'),
      );
      expect(
        parseSdkVersion('3.15.0-edge (main)'),
        Version.parse('3.15.0-edge'),
      );
    });

    test('returns null for an unparsable version', () {
      expect(parseSdkVersion('unknown'), isNull);
      expect(parseSdkVersion(''), isNull);
    });

    test('parses the running SDK version', () {
      expect(runningSdkVersion, isNotNull);
    });
  });

  group('resolveDeprecatedJsInterop', () {
    test('uses the configured value', () {
      for (final value in [true, false]) {
        expect(resolveDeprecatedJsInterop(value, Version(3, 14, 0)), value);
        expect(resolveDeprecatedJsInterop(value, Version(3, 15, 0)), value);
      }
    });

    test('defaults to true before Dart 3.15 or on an unknown SDK', () {
      expect(resolveDeprecatedJsInterop(null, Version(3, 14, 1)), isTrue);
      expect(resolveDeprecatedJsInterop(null, null), isTrue);
    });

    test('defaults to false from the first Dart 3.15 prerelease on', () {
      for (final version in ['3.15.0-0.0.dev', '3.15.0-edge', '3.15.0']) {
        expect(
          resolveDeprecatedJsInterop(null, Version.parse(version)),
          isFalse,
          reason: version,
        );
      }
    });
  });

  test('effectiveDeprecatedJsInterop resolves for the running SDK', () {
    expect(
      effectiveDeprecatedJsInterop(const BuilderOptions({})),
      resolveDeprecatedJsInterop(null, runningSdkVersion),
    );
    for (final value in [true, false]) {
      expect(
        effectiveDeprecatedJsInterop(
          BuilderOptions({deprecatedJsInteropOption: value}),
        ),
        value,
      );
    }
  });

  group('warnIfDeprecatedJsInteropWithPlatformSdk', () {
    late List<LogRecord> warnings;

    setUp(() {
      warnings = [];
      final subscription = Logger.root.onRecord
          .where((record) => record.level == Level.WARNING)
          .listen(warnings.add);
      addTearDown(subscription.cancel);
    });

    test('warns when both options are set', () {
      warnIfDeprecatedJsInteropWithPlatformSdk(false, '/custom/sdk');
      expect(
        warnings.single.message,
        allOf(
          contains('`deprecated-js-interop`'),
          contains('`platform-sdk`'),
          contains('/custom/sdk'),
          contains('--no-deprecated-js-interop'),
        ),
      );
    });

    test('does not warn unless both options are set', () {
      warnIfDeprecatedJsInteropWithPlatformSdk(null, '/custom/sdk');
      warnIfDeprecatedJsInteropWithPlatformSdk(true, null);
      warnIfDeprecatedJsInteropWithPlatformSdk(null, null);
      expect(warnings, isEmpty);
    });
  });

  group('validatedDart2JsArgs', () {
    const userArgs = ['-O4', '--no-deprecated-js-interop', '--minify'];
    late List<LogRecord> warnings;

    setUp(() {
      warnings = [];
      final subscription = Logger.root.onRecord
          .where((record) => record.level == Level.WARNING)
          .listen(warnings.add);
      addTearDown(subscription.cancel);
    });

    test('drops manual flags, which only the option overrides', () {
      // `userArgs` has `--no-deprecated-js-interop`.
      expect(validatedDart2JsArgs(userArgs, deprecatedJsInterop: false), [
        '-O4',
        '--minify',
      ]);
      expect(warnings.single.message, isNot(contains('ignored')));

      warnings.clear();
      expect(validatedDart2JsArgs(userArgs, deprecatedJsInterop: true), [
        '-O4',
        '--minify',
      ]);
      expect(
        warnings.single.message,
        contains('ignored in favor of `--deprecated-js-interop`'),
      );
    });

    test('warns about, but keeps, other overlapping flags', () {
      const args = ['--native-null-assertions', '--enable-experiment=foo'];
      expect(validatedDart2JsArgs(args, deprecatedJsInterop: false), args);
      expect(warnings, hasLength(2));
    });
  });

  group('dart2JsFailureMessage', () {
    final entrypoint = AssetId('a', 'web/main.dart');

    test('includes stdout before stderr', () {
      final message = dart2JsFailureMessage(
        entrypoint,
        ProcessResult(
          0,
          1,
          'web/main.dart:1:8:\nError: └─ dart:html\n',
          'oops',
        ),
      );
      expect(
        message,
        'dart2js failed to compile a|web/main.dart (exit code 1).\n\n'
        'web/main.dart:1:8:\nError: └─ dart:html\n\n'
        'oops',
      );
    });

    test('omits empty output', () {
      final message = dart2JsFailureMessage(
        entrypoint,
        ProcessResult(0, 254, '  \n', 'Error: failed'),
      );
      expect(
        message,
        'dart2js failed to compile a|web/main.dart (exit code 254).\n\n'
        'Error: failed',
      );
    });
  });

  group('platformForDeprecatedJsInterop', () {
    final platform = DartPlatform.register('deprecated_js_interop_test', [
      'core',
      'html',
      'js_interop',
      'js_util',
    ]);

    test('keeps the platform when the libraries are allowed', () {
      expect(platformForDeprecatedJsInterop(platform, true), same(platform));
    });

    test('disables conditional imports of the deprecated libraries', () {
      final result = platformForDeprecatedJsInterop(platform, false);

      expect(result, platform);
      expect(result.supportsConditionalImportOf('html'), isFalse);
      expect(result.supportsConditionalImportOf('js_util'), isFalse);
      expect(result.supportsConditionalImportOf('js_interop'), isTrue);
      expect(result.supportsLibrary('html'), isTrue);
      expect(platform.supportsConditionalImportOf('html'), isTrue);
    });
  });

  // Regression test for https://github.com/dart-lang/build/issues/5268.
  group('an unset option', () {
    final platform = DartPlatform.register('unset_deprecated_js_interop_test', [
      'core',
      'html',
      'js_interop',
    ]);
    final library = ModuleLibrary.fromSource(
      AssetId('a', 'lib/a.dart'),
      "import 'fallback.dart' if (dart.library.html) 'html_impl.dart';\n",
    );

    for (final (sdkVersion, expectedArg, expectedImport) in [
      (Version(3, 14, 0), '--deprecated-js-interop', 'html_impl.dart'),
      (Version(3, 15, 0), '--no-deprecated-js-interop', 'fallback.dart'),
    ]) {
      test('gives modules and compilers the same value on $sdkVersion', () {
        final resolved = resolveDeprecatedJsInterop(null, sdkVersion);

        expect(deprecatedJsInteropArg(resolved), expectedArg);
        expect(
          library.depsForPlatform(
            platformForDeprecatedJsInterop(platform, resolved),
          ),
          {AssetId('a', 'lib/$expectedImport')},
        );
      });
    }
  });
}
