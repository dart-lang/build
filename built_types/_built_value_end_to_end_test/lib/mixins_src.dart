// Copyright (c) 2020, Google Inc. Please see the AUTHORS file for details.
// All rights reserved. Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.
// @dart=2.12

// Test coverage for handling of file types read from a separate file.

import 'package:built_value/built_value.dart';

typedef TypeDef = String Function(String a);

typedef Callback<T> = void Function(T value);

abstract class Mixin {
  @BuiltValueField(serialize: false)
  TypeDef get typeDef;
}

// Don't fail on encountering new mixin syntax.
mixin Foo {}

mixin FunctionMixin {
  Function get mixinBareFunction;
  Future<void> Function(int, double) get mixinPositionalFunction;
  Future<void> Function(int, [double]) get mixinOptionalFunction;
  Future<void> Function(int x, double y) get mixinPositionalNamedFunction;
  Future<void> Function(int x, {int y, double z}) get mixinNamedFunction;
  Future<void> Function(int x, {required int y, required double z})
      get mixinRequiredNamedFunction;
}

mixin NullableFunctionMixin {
  String? Function(int?, [double?]) get positional;
  String? Function(int?, {double? y, required int? z}) get named;
  int? Function(String?)? Function(void Function(int?)?) get nested;
  Callback<String?> get callback;
}
