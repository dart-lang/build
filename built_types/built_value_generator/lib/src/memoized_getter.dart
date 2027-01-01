library;

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:built_value/built_value.dart';
import 'dart_types.dart';
import 'metadata.dart' show metadataToStringValue;

part 'memoized_getter.g.dart';

abstract class MemoizedGetter
    implements Built<MemoizedGetter, MemoizedGetterBuilder> {
  String get returnType;
  NullabilitySuffix get nullabilitySuffix;
  String get name;

  factory MemoizedGetter([void Function(MemoizedGetterBuilder) updates]) =
      _$MemoizedGetter;
  MemoizedGetter._();

  bool get isNullable => nullabilitySuffix == NullabilitySuffix.question;

  static Iterable<MemoizedGetter> fromClassElement(
    ParsedLibraryResult parsedLibrary,
    InterfaceElement classElement,
  ) {
    return classElement.fields
        .where(
          (field) =>
              field.getter != null &&
              !field.getter!.isAbstract &&
              field.getter!.metadata.annotations.any(
                (metadata) => metadataToStringValue(metadata) == 'memoized',
              ),
        )
        .map(
          (field) => MemoizedGetter(
            (b) => b
              ..returnType = _returnType(parsedLibrary, field.getter!)
              ..nullabilitySuffix = field.getter!.returnType.nullabilitySuffix
              ..name = field.displayName,
          ),
        )
        .toList();
  }

  /// The return type of [getter] plus any import prefix, without any
  /// nullability suffix.
  static String _returnType(
    ParsedLibraryResult parsedLibrary,
    GetterElement getter,
  ) {
    final node =
        parsedLibrary.getFragmentDeclaration(getter.firstFragment)?.node;
    final typeFromAst =
        node is MethodDeclaration ? node.returnType?.toSource() : null;

    // If the type does not have an import prefix, prefer the element result.
    if (typeFromAst == null || !typeFromAst.contains('.')) {
      return DartTypes.getName(getter.returnType);
    }

    return typeFromAst.endsWith('?')
        ? typeFromAst.substring(0, typeFromAst.length - 1)
        : typeFromAst;
  }
}
