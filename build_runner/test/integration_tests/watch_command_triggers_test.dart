// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

@Tags(['integration3'])
library;

import 'package:build_runner/src/logging/build_log.dart';
import 'package:test/test.dart';

import '../common/common.dart';

void main() {
  test('watch command triggers', () async {
    final tester = BuildRunnerTester(await Pubspecs.load());

    String buildYaml({required String trigger}) =>
        '''
builders:
  triggered_builder:
    import: 'package:pkg/builder.dart'
    builder_factories: ['triggeredBuilderFactory']
    build_extensions: {'.dart': ['.txt']}
    auto_apply: 'root_package'
    build_to: 'cache'

targets:
  \$default:
    builders:
      pkg:triggered_builder:
        options: {run_only_if_triggered: true}

triggers:
  pkg:triggered_builder:
    - annotation $trigger
''';

    tester.writePackage(
      name: 'pkg',
      dependencies: ['build', 'build_runner'],
      files: {
        'build.yaml': buildYaml(trigger: 'neither'),
        'lib/builder.dart': '''
import 'package:build/build.dart';

Builder triggeredBuilderFactory(_) => TriggeredBuilder();

class TriggeredBuilder implements Builder {
  @override Map<String, List<String>> get buildExtensions
      => {'.dart': ['.txt']};
  @override Future<void> build(BuildStep b) async {
    await b.writeAsString(b.inputId.changeExtension('.txt'), 'triggered');
  }
}
''',
        'lib/a.dart': '@first\nclass A {}',
        'lib/b.dart': '@second\nclass B {}',
      },
    );
    const generated = 'pkg/.dart_tool/build/generated/pkg/lib';

    final watch = await tester.start(
      'pkg',
      'dart run build_runner watch --force-jit',
    );
    await watch.expect(BuildLog.successPattern);
    expect(tester.read('$generated/a.txt'), isNull);
    expect(tester.read('$generated/b.txt'), isNull);

    // Only the triggers change.
    tester.write('pkg/build.yaml', buildYaml(trigger: 'first'));
    await watch.expect(BuildLog.successPattern);
    expect(tester.read('$generated/a.txt'), 'triggered');
    expect(tester.read('$generated/b.txt'), isNull);

    // Only the triggers change, for the second time.
    tester.write('pkg/build.yaml', buildYaml(trigger: 'second'));
    await watch.expect(BuildLog.successPattern);
    expect(tester.read('$generated/b.txt'), 'triggered');
  });
}
