// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The packages in this repo that the canary package depends on.
const _buildPackages = [
  'build',
  'build_config',
  'build_daemon',
  'build_runner',
  'build_test',
];

/// Checks that `build_runner` and `build_test` work with `analyzer` at HEAD of
/// dart-lang/sdk.
///
/// Creates a package in [workDir] that uses the latest published
/// `build_runner` and `build_test`, overrides `analyzer` with HEAD, runs a
/// build with a builder that resolves code, and runs a test that resolves
/// code.
///
/// If [buildRepo] is passed, the packages of this repo are taken from that
/// checkout instead of from pub, so that unreleased changes are checked too.
///
/// Throws a [ProcessException] if any step fails.
Future<void> runAnalyzerCanary(String workDir, {String? buildRepo}) async {
  final sdkDir = p.join(workDir, 'sdk');
  final buildDir = p.join(workDir, 'build');
  final packageDir = p.join(workDir, 'canary');

  await _run('git', [
    'clone',
    '--depth',
    '1',
    '--filter=blob:none',
    '--sparse',
    'https://github.com/dart-lang/sdk.git',
    sdkDir,
  ]);
  await _run('git', [
    '-C',
    sdkDir,
    'sparse-checkout',
    'set',
    'pkg/analyzer',
    'pkg/_fe_analyzer_shared',
  ]);
  await _run('git', ['-C', sdkDir, 'log', '-1', '--format=%H %s']);

  // In the SDK repo these packages resolve as part of its pub workspace; drop
  // that so they can be used as path dependencies.
  for (final package in ['analyzer', '_fe_analyzer_shared']) {
    final pubspec = File(p.join(sdkDir, 'pkg', package, 'pubspec.yaml'));
    pubspec.writeAsStringSync(
      pubspec.readAsStringSync().replaceAll(
        RegExp(r'^resolution: workspace$', multiLine: true),
        '',
      ),
    );
  }

  final overrides = {
    'analyzer': p.join(sdkDir, 'pkg', 'analyzer'),
    '_fe_analyzer_shared': p.join(sdkDir, 'pkg', '_fe_analyzer_shared'),
  };
  if (buildRepo != null) {
    // Copies, so that dropping `resolution: workspace` leaves the checkout
    // unchanged.
    for (final package in _buildPackages) {
      final copy = p.join(buildDir, package);
      _copyPackage(p.join(buildRepo, package), copy);
      overrides[package] = copy;
    }
  }

  _writePackage(packageDir, overrides);
  await _run('dart', ['pub', 'get'], workingDirectory: packageDir);
  await _run('dart', [
    'run',
    'build_runner',
    'build',
  ], workingDirectory: packageDir);
  await _run('dart', ['test'], workingDirectory: packageDir);
}

/// Copies the package at [from] to [to] without its `.dart_tool` and with
/// `resolution: workspace` dropped, so that it can be a path dependency.
void _copyPackage(String from, String to) {
  for (final entity in Directory(from).listSync(recursive: true)) {
    if (entity is! File) continue;
    final relative = p.relative(entity.path, from: from);
    if (p.split(relative).first == '.dart_tool') continue;
    final copy = File(p.join(to, relative));
    copy.parent.createSync(recursive: true);
    entity.copySync(copy.path);
  }
  final pubspec = File(p.join(to, 'pubspec.yaml'));
  pubspec.writeAsStringSync(
    pubspec.readAsStringSync().replaceAll(
      RegExp(r'^resolution: workspace$', multiLine: true),
      '',
    ),
  );
}

void _writePackage(String packageDir, Map<String, String> overrides) {
  Directory(p.join(packageDir, 'lib')).createSync(recursive: true);
  Directory(p.join(packageDir, 'test')).createSync(recursive: true);
  final dependencyOverrides = [
    for (final MapEntry(:key, :value) in overrides.entries)
      '  $key:\n    path: ${jsonEncode(p.absolute(value))}',
  ].join('\n');
  File(p.join(packageDir, 'pubspec.yaml')).writeAsStringSync('''
name: analyzer_canary
publish_to: none
environment:
  sdk: ^3.11.0
dependencies:
  build: any
dev_dependencies:
  build_runner: any
  build_test: any
  test: any
dependency_overrides:
$dependencyOverrides
''');
  // A builder that resolves code, so the build uses the analyzer API rather
  // than only compiling against it. It is local rather than a published
  // generator, because a generator that does not yet support the latest
  // `build` would hold back `build_runner` and `build_test` too.
  File(p.join(packageDir, 'build.yaml')).writeAsStringSync('''
builders:
  canary:
    import: package:analyzer_canary/builder.dart
    builder_factories: [canaryBuilder]
    build_extensions: {.dart: [.canary.txt]}
    auto_apply: root_package
    build_to: cache
''');
  File(p.join(packageDir, 'lib', 'builder.dart')).writeAsStringSync(r'''
import 'package:build/build.dart';

Builder canaryBuilder(BuilderOptions _) => _CanaryBuilder();

class _CanaryBuilder implements Builder {
  @override
  final buildExtensions = const {
    '.dart': ['.canary.txt'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final library = await buildStep.inputLibrary;
    await buildStep.writeAsString(
      buildStep.inputId.changeExtension('.canary.txt'),
      library.classes.map((c) => c.name).join(', '),
    );
  }
}
''');
  // `resolveSource` puts the source in a package that is not in
  // `package_config.json`, so analyzer has to find the package from the
  // file's path. A build of real packages rarely does that, and that lookup is
  // all that analyzer 14.8 broke.
  File(p.join(packageDir, 'test', 'resolve_test.dart')).writeAsStringSync(r'''
import 'package:build_test/build_test.dart';
import 'package:test/test.dart';

void main() {
  test('resolves a package that is not in package_config.json', () async {
    final library = await resolveSource(
      'library canary; class A {}',
      (resolver) => resolver.findLibraryByName('canary'),
    );
    expect(library, isNotNull);
  });
}
''');
}

/// Runs [executable] with its output going to this process's output, throwing
/// a [ProcessException] if it fails.
Future<void> _run(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) async {
  print('> $executable ${arguments.join(' ')}');
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    mode: ProcessStartMode.inheritStdio,
  );
  final exitCode = await process.exitCode;
  if (exitCode != 0) {
    throw ProcessException(executable, arguments, '', exitCode);
  }
}
