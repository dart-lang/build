// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';

import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:build_web_compilers/src/build_modules/build_modules.dart';
import 'package:build_web_compilers/src/ddc_frontend_server_builder.dart';
import 'package:build_web_compilers/src/platforms.dart';
import 'package:test/test.dart';

void main() {
  setUp(_resetFrontendServerState);
  tearDown(_resetFrontendServerState);

  test('fails when the entrypoint of the app is not known', () async {
    // Neither `WebEntrypointMarkerBuilder` nor `WebEntrypointBuilder` has run
    // in this process. The module must not be compiled as if it were the app.
    initializePlatforms();
    final source = AssetId('a', 'lib/a.dart');
    final module = source.changeExtension('.ddc.module');

    final result = await testBuilders(
      [DdcFrontendServerBuilder()],
      {
        '$source': 'int x = 0;',
        '$module': jsonEncode(
          Module(source, [source], const [], ddcPlatform, true).toJson(),
        ),
      },
      outputs: {},
    );

    expect(result.succeeded, isFalse);
    expect(
      result.errors.join('\n'),
      allOf(
        contains('Unable to compile $module with the Frontend Server'),
        contains('the entrypoint of the app is not known'),
        contains('dart run build_runner clean'),
      ),
    );
    expect(frontendServerState.entrypointAssetId, isNull);
  });

  test('loads the entrypoint the marker builder recorded', () async {
    // In a new process the marker builder is not run again if no source
    // changed, but what it recorded in an earlier build is still there.
    initializePlatforms();
    final entrypoint = AssetId('app', 'web/main.dart');
    final source = AssetId('a', 'lib/a.dart');
    final module = source.changeExtension('.ddc.module');

    final result = await testBuilders(
      [DdcFrontendServerBuilder()],
      {
        'a|web/.web.entrypoint.json': jsonEncode({'entrypoint': '$entrypoint'}),
        '$source': 'int x = 0;',
        '$module': jsonEncode(
          Module(source, [source], const [], ddcPlatform, true).toJson(),
        ),
      },
      outputs: {},
    );

    expect(frontendServerState.entrypointAssetId, entrypoint);
    // This entrypoint can't be read from package `a`, so the step fails
    // further on, and no longer because the entrypoint is not known.
    expect(
      result.errors.join('\n'),
      allOf(
        contains("can't be read from this package and was not staged"),
        isNot(contains('is not known')),
      ),
    );
  });

  test(
    'fails when the entrypoint can neither be read nor was staged',
    () async {
      // The entrypoint is known, but it is generated in another package and
      // `WebEntrypointMarkerBuilder` has not staged it in this process.
      initializePlatforms();
      final entrypoint = AssetId('app', 'web/main.dart');
      frontendServerState.entrypointAssetId = entrypoint;
      final source = AssetId('a', 'lib/a.dart');
      final module = source.changeExtension('.ddc.module');

      final result = await testBuilders(
        [DdcFrontendServerBuilder()],
        {
          '$source': 'int x = 0;',
          '$module': jsonEncode(
            Module(source, [source], const [], ddcPlatform, true).toJson(),
          ),
        },
        outputs: {},
      );

      expect(result.succeeded, isFalse);
      expect(
        result.errors.join('\n'),
        allOf(
          contains('Unable to compile $module with the Frontend Server'),
          contains("can't be read from this package and was not staged"),
          contains('dart run build_runner clean'),
        ),
      );
    },
  );
}

void _resetFrontendServerState() {
  frontendServerState
    ..entrypointAssetId = null
    ..stagedEntrypointAssetId = null
    ..appSources = const []
    ..needsRecompileRestart = false;
}
