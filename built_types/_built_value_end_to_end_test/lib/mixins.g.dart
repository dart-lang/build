// GENERATED CODE - DO NOT MODIFY BY HAND
// @dart=2.12

part of 'mixins.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

Serializer<UsesMixin> _$usesMixinSerializer = _$UsesMixinSerializer();

class _$UsesMixinSerializer implements StructuredSerializer<UsesMixin> {
  @override
  final Iterable<Type> types = const [UsesMixin, _$UsesMixin];
  @override
  final String wireName = 'UsesMixin';

  @override
  Iterable<Object?> serialize(Serializers serializers, UsesMixin object,
      {FullType specifiedType = FullType.unspecified}) {
    return <Object?>[];
  }

  @override
  UsesMixin deserialize(Serializers serializers, Iterable<Object?> serialized,
      {FullType specifiedType = FullType.unspecified}) {
    return UsesMixinBuilder().build();
  }
}

class _$UsesMixin extends UsesMixin {
  @override
  final String Function(String) typeDef;

  factory _$UsesMixin([void Function(UsesMixinBuilder)? updates]) =>
      (UsesMixinBuilder()..update(updates))._build();

  _$UsesMixin._({required this.typeDef}) : super._();
  @override
  UsesMixin rebuild(void Function(UsesMixinBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  UsesMixinBuilder toBuilder() => UsesMixinBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is UsesMixin && typeDef == other.typeDef;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, typeDef.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'UsesMixin')..add('typeDef', typeDef))
        .toString();
  }
}

class UsesMixinBuilder implements Builder<UsesMixin, UsesMixinBuilder> {
  _$UsesMixin? _$v;

  String Function(String)? _typeDef;
  String Function(String)? get typeDef => _$this._typeDef;
  set typeDef(String Function(String)? typeDef) => _$this._typeDef = typeDef;

  UsesMixinBuilder();

  UsesMixinBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _typeDef = $v.typeDef;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(UsesMixin other) {
    _$v = other as _$UsesMixin;
  }

  @override
  void update(void Function(UsesMixinBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  UsesMixin build() => _build();

  _$UsesMixin _build() {
    final _$result = _$v ??
        _$UsesMixin._(
          typeDef: BuiltValueNullFieldError.checkNotNull(
              typeDef, r'UsesMixin', 'typeDef'),
        );
    replace(_$result);
    return _$result;
  }
}

class _$GetsCorrectFieldsViaMixins extends GetsCorrectFieldsViaMixins {
  @override
  final int shouldBeAField;

  factory _$GetsCorrectFieldsViaMixins(
          [void Function(GetsCorrectFieldsViaMixinsBuilder)? updates]) =>
      (GetsCorrectFieldsViaMixinsBuilder()..update(updates))._build();

  _$GetsCorrectFieldsViaMixins._({required this.shouldBeAField}) : super._();
  @override
  GetsCorrectFieldsViaMixins rebuild(
          void Function(GetsCorrectFieldsViaMixinsBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  GetsCorrectFieldsViaMixinsBuilder toBuilder() =>
      GetsCorrectFieldsViaMixinsBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is GetsCorrectFieldsViaMixins &&
        shouldBeAField == other.shouldBeAField;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, shouldBeAField.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'GetsCorrectFieldsViaMixins')
          ..add('shouldBeAField', shouldBeAField))
        .toString();
  }
}

class GetsCorrectFieldsViaMixinsBuilder
    implements
        Builder<GetsCorrectFieldsViaMixins, GetsCorrectFieldsViaMixinsBuilder> {
  _$GetsCorrectFieldsViaMixins? _$v;

  int? _shouldBeAField;
  int? get shouldBeAField => _$this._shouldBeAField;
  set shouldBeAField(int? shouldBeAField) =>
      _$this._shouldBeAField = shouldBeAField;

  GetsCorrectFieldsViaMixinsBuilder();

  GetsCorrectFieldsViaMixinsBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _shouldBeAField = $v.shouldBeAField;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(GetsCorrectFieldsViaMixins other) {
    _$v = other as _$GetsCorrectFieldsViaMixins;
  }

  @override
  void update(void Function(GetsCorrectFieldsViaMixinsBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  GetsCorrectFieldsViaMixins build() => _build();

  _$GetsCorrectFieldsViaMixins _build() {
    final _$result = _$v ??
        _$GetsCorrectFieldsViaMixins._(
          shouldBeAField: BuiltValueNullFieldError.checkNotNull(
              shouldBeAField, r'GetsCorrectFieldsViaMixins', 'shouldBeAField'),
        );
    replace(_$result);
    return _$result;
  }
}

class _$NullableFunctionsValue extends NullableFunctionsValue {
  @override
  final String? Function(int?, [double?]) positional;
  @override
  final String? Function(int?, {double? y, required int? z}) named;
  @override
  final int? Function(String?)? Function(void Function(int?)?) nested;
  @override
  final void Function(String?) callback;
  String? Function(int?)? __describe;

  factory _$NullableFunctionsValue(
          [void Function(NullableFunctionsValueBuilder)? updates]) =>
      (NullableFunctionsValueBuilder()..update(updates))._build();

  _$NullableFunctionsValue._(
      {required this.positional,
      required this.named,
      required this.nested,
      required this.callback})
      : super._();
  @override
  String? Function(int?) get describe => __describe ??= super.describe;

  @override
  NullableFunctionsValue rebuild(
          void Function(NullableFunctionsValueBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  NullableFunctionsValueBuilder toBuilder() =>
      NullableFunctionsValueBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is NullableFunctionsValue &&
        positional == other.positional &&
        named == other.named &&
        nested == other.nested &&
        callback == other.callback;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, positional.hashCode);
    _$hash = $jc(_$hash, named.hashCode);
    _$hash = $jc(_$hash, nested.hashCode);
    _$hash = $jc(_$hash, callback.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'NullableFunctionsValue')
          ..add('positional', positional)
          ..add('named', named)
          ..add('nested', nested)
          ..add('callback', callback))
        .toString();
  }
}

class NullableFunctionsValueBuilder
    implements Builder<NullableFunctionsValue, NullableFunctionsValueBuilder> {
  _$NullableFunctionsValue? _$v;

  String? Function(int?, [double?])? _positional;
  String? Function(int?, [double?])? get positional => _$this._positional;
  set positional(String? Function(int?, [double?])? positional) =>
      _$this._positional = positional;

  String? Function(int?, {double? y, required int? z})? _named;
  String? Function(int?, {double? y, required int? z})? get named =>
      _$this._named;
  set named(String? Function(int?, {double? y, required int? z})? named) =>
      _$this._named = named;

  int? Function(String?)? Function(void Function(int?)?)? _nested;
  int? Function(String?)? Function(void Function(int?)?)? get nested =>
      _$this._nested;
  set nested(int? Function(String?)? Function(void Function(int?)?)? nested) =>
      _$this._nested = nested;

  void Function(String?)? _callback;
  void Function(String?)? get callback => _$this._callback;
  set callback(void Function(String?)? callback) => _$this._callback = callback;

  NullableFunctionsValueBuilder();

  NullableFunctionsValueBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _positional = $v.positional;
      _named = $v.named;
      _nested = $v.nested;
      _callback = $v.callback;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(NullableFunctionsValue other) {
    _$v = other as _$NullableFunctionsValue;
  }

  @override
  void update(void Function(NullableFunctionsValueBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  NullableFunctionsValue build() => _build();

  _$NullableFunctionsValue _build() {
    final _$result = _$v ??
        _$NullableFunctionsValue._(
          positional: BuiltValueNullFieldError.checkNotNull(
              positional, r'NullableFunctionsValue', 'positional'),
          named: BuiltValueNullFieldError.checkNotNull(
              named, r'NullableFunctionsValue', 'named'),
          nested: BuiltValueNullFieldError.checkNotNull(
              nested, r'NullableFunctionsValue', 'nested'),
          callback: BuiltValueNullFieldError.checkNotNull(
              callback, r'NullableFunctionsValue', 'callback'),
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
