// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';

import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:build_web_compilers/builders.dart';
import 'package:build_web_compilers/src/build_modules/build_modules.dart';
import 'package:build_web_compilers/src/platforms.dart';
import 'package:build_web_compilers/src/web_entrypoint_marker_builder.dart';
import 'package:test/test.dart';

void main() {
  setUp(_resetFrontendServerState);
  tearDown(_resetFrontendServerState);

  test('prefers a web entrypoint over a test entrypoint', () async {
    final generateEntrypoint = TestBuilder(
      buildExtensions: replaceExtension('.template', '.dart'),
    );

    await testBuilders(
      [generateEntrypoint, WebEntrypointMarkerBuilder(usesWebHotReload: true)],
      {
        'a|web/\$web\$': '',
        'a|web/generated_main.template': 'void main() {}',
        'a|test/app_test.dart': 'void main() {}',
      },
      outputs: {
        'a|web/generated_main.dart': 'void main() {}',
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('a|web/generated_main.dart'),
        ),
      },
    );
  });

  test(
    'falls back to a test entrypoint when there is no web entrypoint',
    () async {
      await testBuilders(
        [WebEntrypointMarkerBuilder(usesWebHotReload: true)],
        {'a|web/\$web\$': '', 'a|test/app_test.dart': 'void main() {}'},
        outputs: {
          'a|web/.web.entrypoint.json': decodedMatches(
            contains('a|test/app_test.dart'),
          ),
        },
      );
    },
  );

  test('uses configured entrypoint directory order', () async {
    await testBuilders(
      [
        webEntrypointMarkerBuilder(
          const BuilderOptions({
            'web-hot-reload': true,
            'web-assets-path': 'test,web',
          }),
        ),
      ],
      {
        'a|web/\$web\$': '',
        'a|web/main.dart': 'void main() {}',
        'a|test/app_test.dart': 'void main() {}',
      },
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('a|test/app_test.dart'),
        ),
      },
    );
  });

  test('prefers `main.dart` over an earlier alphabetical entrypoint', () async {
    await testBuilders(
      [WebEntrypointMarkerBuilder(usesWebHotReload: true)],
      {
        'a|web/\$web\$': '',
        'a|web/a_main.dart': 'void main() {}',
        'a|web/main.dart': 'void main() {}',
      },
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('a|web/main.dart'),
        ),
      },
    );
  });

  test('prefers an entrypoint closer to the searched directory', () async {
    await testBuilders(
      [WebEntrypointMarkerBuilder(usesWebHotReload: true)],
      {
        'a|web/\$web\$': '',
        'a|web/debug/main.dart': 'void main() {}',
        'a|web/zzz.dart': 'void main() {}',
      },
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('a|web/zzz.dart'),
        ),
      },
    );
  });

  test('ignores whitespace around configured entrypoint directories', () async {
    await testBuilders(
      [
        webEntrypointMarkerBuilder(
          const BuilderOptions({
            'web-hot-reload': true,
            'web-assets-path': ' test , web ',
          }),
        ),
      ],
      {
        'a|web/\$web\$': '',
        'a|web/main.dart': 'void main() {}',
        'a|test/app_test.dart': 'void main() {}',
      },
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('a|test/app_test.dart'),
        ),
      },
    );
  });

  test('accepts entrypoint directories specified as a list', () async {
    await testBuilders(
      [
        webEntrypointMarkerBuilder(
          const BuilderOptions({
            'web-hot-reload': true,
            'web-assets-path': ['test', 'web'],
          }),
        ),
      ],
      {
        'a|web/\$web\$': '',
        'a|web/main.dart': 'void main() {}',
        'a|test/app_test.dart': 'void main() {}',
      },
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('a|test/app_test.dart'),
        ),
      },
    );
  });

  test('rejects an unusable entrypoint directory configuration', () {
    for (final invalidValue in [42, '', ' , ', <String>[]]) {
      expect(
        () => webEntrypointMarkerBuilder(
          BuilderOptions({
            'web-hot-reload': true,
            'web-assets-path': invalidValue,
          }),
        ),
        throwsA(isA<ArgumentError>()),
        reason: 'Expected `$invalidValue` to be rejected.',
      );
    }
  });

  test('stages a generated entrypoint in the scratch space', () async {
    // The entrypoint is generated, so it can only be
    // read from a build step in its own package.
    // Staging it is what makes it available to
    // the DDC builds of other packages.
    final generateEntrypoint = TestBuilder(
      buildExtensions: replaceExtension('.template', '.dart'),
    );

    // The scratch space is deleted once the build is over,
    // so the staged file has to be read from within the build.
    final readStagedEntrypoint = TestBuilder(
      buildExtensions: replaceExtension(
        '.web.entrypoint.json',
        '.web.entrypoint.staged',
      ),
      build: (buildStep, _) async {
        final scratchSpace = await buildStep.fetchResource(
          scratchSpaceResource,
        );
        final entrypoint = AssetId(
          buildStep.inputId.package,
          'web/generated_main.dart',
        );
        await buildStep.writeAsString(
          buildStep.allowedOutputs.single,
          await scratchSpace.fileFor(entrypoint).readAsString(),
        );
      },
    );

    await testBuilders(
      [
        generateEntrypoint,
        WebEntrypointMarkerBuilder(usesWebHotReload: true),
        readStagedEntrypoint,
      ],
      {'a|web/\$web\$': '', 'a|web/generated_main.template': 'void main() {}'},
      outputs: {
        'a|web/generated_main.dart': 'void main() {}',
        'a|web/.web.entrypoint.json': decodedMatches(
          contains('web/generated_main.dart'),
        ),
        'a|web/.web.entrypoint.staged': 'void main() {}',
      },
    );

    // The staged file is also there when a previous test left one behind, so
    // check the signal `DdcFrontendServerBuilder` actually branches on.
    expect(
      frontendServerState.stagedEntrypointAssetId,
      AssetId('a', 'web/generated_main.dart'),
    );
  });

  test('stages the sources the entrypoint reaches '
      'and depends on them', () async {
    // In a new process with a warm build cache, nothing else stages them
    // before the first DDC build, and nothing else runs this builder again
    // when one of them changes.
    initializePlatforms();
    final entrypoint = AssetId('a', 'web/reaching_main.dart');
    final imported = AssetId('a', 'lib/reached_import.dart');
    final dependency = AssetId('b', 'lib/reached_dependency.dart');

    final readStagedSources = TestBuilder(
      buildExtensions: replaceExtension(
        '.web.entrypoint.json',
        '.web.entrypoint.staged',
      ),
      build: (buildStep, _) async {
        final scratchSpace = await buildStep.fetchResource(
          scratchSpaceResource,
        );
        await buildStep.writeAsString(
          buildStep.allowedOutputs.single,
          [
            for (final source in [imported, dependency])
              await scratchSpace.fileFor(source).readAsString(),
          ].join('\n'),
        );
      },
    );

    final result = await testBuilders(
      [WebEntrypointMarkerBuilder(usesWebHotReload: true), readStagedSources],
      {
        'a|web/\$web\$': '',
        '$entrypoint': 'void main() {}',
        '${entrypoint.changeExtension('.ddc.module')}': _encodeModule(
          entrypoint,
          dependencies: [imported],
        ),
        '$imported': '// reached import',
        '${imported.changeExtension('.ddc.module')}': _encodeModule(
          imported,
          dependencies: [dependency],
        ),
        '$dependency': '// reached dependency',
        '${dependency.changeExtension('.ddc.module')}': _encodeModule(
          dependency,
        ),
      },
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(contains('$entrypoint')),
        'a|web/.web.entrypoint.staged':
            '// reached import\n// reached dependency',
      },
    );

    expect(
      result.readerWriter.testing.assetsRead,
      containsAll([imported, dependency]),
    );
    // DDC builds of other packages can't read the entrypoint's module, and
    // take the sources of the app from here.
    expect(
      frontendServerState.appSources,
      unorderedEquals([entrypoint, imported, dependency]),
    );
  });

  test(
    'stages the entrypoint when a module it depends on is missing',
    () async {
      // The DDC builds report the missing import, this builder must not fail
      // before they can.
      initializePlatforms();
      final entrypoint = AssetId('a', 'web/incomplete_main.dart');

      final result = await testBuilders(
        [WebEntrypointMarkerBuilder(usesWebHotReload: true)],
        {
          'a|web/\$web\$': '',
          '$entrypoint': 'void main() {}',
          '${entrypoint.changeExtension('.ddc.module')}': _encodeModule(
            entrypoint,
            dependencies: [AssetId('a', 'lib/missing.dart')],
          ),
        },
        outputs: {
          'a|web/.web.entrypoint.json': decodedMatches(contains('$entrypoint')),
        },
      );

      expect(result.succeeded, isTrue);
      expect(frontendServerState.stagedEntrypointAssetId, entrypoint);
    },
  );

  test('records state that a later build step can load', () async {
    // `checkAndDeserializeState` and the marker builder have to agree on where
    // the state is written; a mismatch silently disables all state reuse.
    final loadState = TestBuilder(
      buildExtensions: replaceExtension('.dart', '.loaded'),
      build: (buildStep, _) async {
        // Deliberately not the shared state, which the marker builder in this
        // same build has already populated in memory.
        final state = FrontendServerState();
        final loaded = await state.checkAndDeserializeState(buildStep);
        await buildStep.writeAsString(
          buildStep.allowedOutputs.single,
          '$loaded ${state.entrypointAssetId}',
        );
      },
    );

    await testBuilders(
      [WebEntrypointMarkerBuilder(usesWebHotReload: true), loadState],
      {'a|web/\$web\$': '', 'a|web/main.dart': 'void main() {}'},
      outputs: {
        'a|web/.web.entrypoint.json': decodedMatches(contains('web/main.dart')),
        'a|web/main.loaded': 'true a|web/main.dart',
      },
    );
  });

  test('does not record an entrypoint when there is none', () async {
    await testBuilders(
      [WebEntrypointMarkerBuilder(usesWebHotReload: true)],
      {'a|web/\$web\$': '', 'a|web/no_main.dart': 'int x = 0;'},
      outputs: {'a|web/.web.entrypoint.json': '{}'},
    );

    expect(frontendServerState.entrypointAssetId, isNull);
    expect(frontendServerState.stagedEntrypointAssetId, isNull);
  });

  test(
    'loading state without an entrypoint reports it as not loaded',
    () async {
      final loadState = TestBuilder(
        buildExtensions: replaceExtension('.dart', '.loaded'),
        build: (buildStep, _) async {
          final state = FrontendServerState();
          final loaded = await state.checkAndDeserializeState(buildStep);
          await buildStep.writeAsString(
            buildStep.allowedOutputs.single,
            '$loaded ${state.entrypointAssetId}',
          );
        },
      );

      await testBuilders(
        [loadState],
        {
          'a|web/.web.entrypoint.json': '{}',
          'a|web/main.dart': 'void main() {}',
        },
        outputs: {'a|web/main.loaded': 'false null'},
      );
    },
  );
}

/// Returns the serialized DDC module of the library [source].
String _encodeModule(AssetId source, {List<AssetId> dependencies = const []}) =>
    jsonEncode(
      Module(source, [source], dependencies, ddcPlatform, true).toJson(),
    );

void _resetFrontendServerState() {
  frontendServerState
    ..entrypointAssetId = null
    ..stagedEntrypointAssetId = null
    ..appSources = const []
    ..needsRecompileRestart = false
    ..fesScratchSpace = null;
}
