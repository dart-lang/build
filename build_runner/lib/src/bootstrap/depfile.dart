// Copyright (c) 2025, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

import 'high_resolution_mtime.dart';

/// A depfile, as written by `dart compile kernel ... --depfile=<output>`.
///
/// It contains the output path followed by a colon then a space-separated list
/// of input paths. Spaces in paths are backslash-escaped.
class Depfile {
  final String outputPath;
  final String depfilePath;
  final String digestPath;

  DepfileContent? _content;

  Depfile({
    required this.outputPath,
    required this.depfilePath,
    required this.digestPath,
  });

  /// Checks whether the inputs mentioned in the depfile are fresh.
  ///
  /// They are fresh if the output exists, the depfile exists, the digest file
  /// exists, the depfile was written for [outputPath] and none of the input
  /// files has changed.
  ///
  /// Set [digestsAreFresh] if digests were very recently updated. Then, they
  /// will be re-used from disk if possible instead of recomputed.
  FreshnessResult checkFreshness({required bool digestsAreFresh}) {
    final outputFile = File(outputPath);
    final depsFile = File(depfilePath);
    final digestFile = File(digestPath);

    if (!outputFile.existsSync() ||
        !depsFile.existsSync() ||
        !digestFile.existsSync()) {
      return FreshnessResult(outputIsFresh: false);
    }

    final content = _content ??= _readContent();

    // Paths in the depfile are absolute. If the output was copied or moved from
    // somewhere else then they are the inputs of the original, not of this
    // output.
    //
    // Canonicalize because `dart compile kernel` does. Don't use `p.equals`, it
    // returns `false` for `/x/.dart_tool` and `./.dart_tool` in `/x`.
    if (p.canonicalize(content.outputPath) != p.canonicalize(outputPath)) {
      return FreshnessResult(outputIsFresh: false);
    }

    // Digests are computed after the compile. If any file was modified during
    // the compile then we can't know if the output is fresh, because we can't
    // know if the compiler used the original or modified file. Check for that
    // case by comparing timestamps.
    final stampPath = '$digestPath.stamp';
    if (File(stampPath).existsSync()) {
      if (HighResolutionMtime.hasModifiedBetween(
        paths: content.inputPaths,
        startStampPath: stampPath,
        endStampPath: digestPath,
      )) {
        return FreshnessResult(outputIsFresh: false);
      }
    }

    final digests = digestFile.readAsStringSync();

    if (digestsAreFresh) {
      return FreshnessResult(outputIsFresh: true, digest: digests);
    }

    final expectedDigests = _digestPaths();
    if (digests == expectedDigests) {
      return FreshnessResult(outputIsFresh: true, digest: digests);
    } else {
      return FreshnessResult(outputIsFresh: false);
    }
  }

  /// Checks whether [path] is mentioned in the depfile.
  ///
  /// Uses the paths loaded by the most recent [checkFreshness] or
  /// [writeDigest], throws if neither was called.
  bool isDependency(String path) => _content!.inputPaths.contains(path);

  /// Updates the compilation stamp to the current time then waits until the
  /// filesystem clock has advanced.
  ///
  /// This ensures that the next write by any tool will have a distinguishably
  /// later timestamp.
  Future<void> updateStamp() async {
    final stampPath = '$digestPath.stamp';
    File(stampPath)
      ..createSync(recursive: true)
      ..writeAsBytesSync(const []);
    await HighResolutionMtime.waitForNewMtime(stampPath);
  }

  /// Writes a digest of all input files mentioned in [depfilePath] to
  /// [digestPath].
  void writeDigest() {
    _content = _readContent();
    File(digestPath).writeAsStringSync(_digestPaths());
  }

  DepfileContent _readContent() => parse(File(depfilePath).readAsStringSync());

  @visibleForTesting
  static DepfileContent parse(String deps) {
    // The depfile has the output path followed by a colon then a
    // space-separated list of input paths. Backslashes and spaces in paths are
    // backslash escaped.

    final items = deps
        // Temporarily replace escaped spaces with the null character since it's
        // not allowed in filenames.
        .replaceAll(r'\ ', '\u0000')
        // And unescape backslashes.
        .replaceAll(r'\\', r'\')
        .split(' ');

    // The first item is the output path followed by a colon. If the colon is
    // missing then the file is corrupt: return an empty path, which won't match
    // any output.
    final output = items.first.replaceAll('\u0000', ' ');
    final outputPath = output.endsWith(':')
        ? output.substring(0, output.length - 1)
        : '';

    final inputPaths = <String>{};
    for (var i = 1; i != items.length; ++i) {
      final item = items[i];
      final path = item.replaceAll('\u0000', ' ');
      // File ends in a newline.
      var parsedPath = i == items.length - 1
          ? path.substring(0, path.length - 1)
          : path;
      if (parsedPath.startsWith('file://')) {
        parsedPath = Uri.parse(parsedPath).toFilePath();
      }
      inputPaths.add(parsedPath);
    }
    return (outputPath: outputPath, inputPaths: inputPaths);
  }

  String _digestPaths() {
    final digestSink = AccumulatorSink<Digest>();
    final result = md5.startChunkedConversion(digestSink);
    for (final path in _content!.inputPaths) {
      final file = File(path);
      if (file.existsSync()) {
        result.add([1]);
        final bytes = file.readAsBytesSync();
        result.add(bytes);
      } else {
        result.add([0]);
      }
    }
    result.close();
    return base64.encode(digestSink.events.first.bytes);
  }
}

/// The output path and input paths parsed from a depfile.
typedef DepfileContent = ({String outputPath, Set<String> inputPaths});

/// Whether an output is fresh according to its depfile.
class FreshnessResult {
  final bool outputIsFresh;

  /// If the output is fresh, the digest of inputs and output.
  final String? digest;

  FreshnessResult({required this.outputIsFresh, this.digest});
}
