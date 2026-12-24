// Copyright (c) 2020, Google Inc. Please see the AUTHORS file for details.
// All rights reserved. Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.
// @dart=2.12

import 'package:_built_value_end_to_end_test/mixins.dart';
import 'package:test/test.dart';

void main() {
  group(GetsCorrectFieldsViaMixins, () {
    test('has correct fields', () {
      // If it has any unwanted fields they will not be nullable so this will
      // throw.
      final value = GetsCorrectFieldsViaMixins((b) => b..shouldBeAField = 1);
      expect(value.shouldBeAField, 1);
    });
  });

  group(NullableFunctionsValue, () {
    final received = <String?>[];
    final value = NullableFunctionsValue((b) => b
      ..positional = ((x, [y]) => x?.toString())
      ..named = ((x, {y, required z}) => z?.toString())
      ..nested = ((f) => null)
      ..callback = received.add);

    test('passes null through inherited function fields', () {
      expect(value.positional(null, null), null);
      expect(value.named(null, y: null, z: null), null);
      expect(value.nested(null), null);
      value.callback(null);
      expect(received, [null]);
    });

    test('caches memoized function taking and returning null', () {
      expect(value.describe(null), null);
      expect(value.describe(1), '1');
      expect(value.describe, same(value.describe));
    });
  });
}
