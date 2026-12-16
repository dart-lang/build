// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:build_development_tools/analyzer_canary.dart';

/// Runs the analyzer canary.
///
/// With `--build-repo`, uses the packages of this repo from that checkout
/// instead of the published ones.
///
/// See `.github/workflows/analyzer_canary.yaml`.
Future<void> main(List<String> args) async {
  final usage =
      'Usage: dart run tool/bin/analyzer_canary.dart '
      '[--build-repo=<dir>] <work_dir>';
  String? buildRepo;
  final positional = <String>[];
  for (final arg in args) {
    if (arg.startsWith('--build-repo=')) {
      buildRepo = arg.substring('--build-repo='.length);
    } else {
      positional.add(arg);
    }
  }
  if (positional.length != 1) {
    print(usage);
    exit(64);
  }
  await runAnalyzerCanary(positional.single, buildRepo: buildRepo);
}
