import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:logging/logging.dart';

final _log = Logger('FreezedToTsConverter');

class FreezedToTsConverter {
  final Set<String> _knownFreezedClasses = {};
  final Set<String> _knownEnums = {};

  static const _ignoredPackages = {
    'cloud_firestore',
    'firebase_core',
    'freezed_annotation',
    'json_annotation',
    'flutter',
    'meta',
    'equatable',
  };

  void learn(String dartCode) {
    final parseResult = parseString(
      content: dartCode,
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );
    final compilationUnit = parseResult.unit;

    for (final declaration in compilationUnit.declarations) {
      if (declaration is ClassDeclaration && declaration.metadata.any((m) => m.name.name == 'freezed')) {
        final className = declaration.name.lexeme;
        _log.info('Learning freezed class $className');
        _knownFreezedClasses.add(className);
      } else if (declaration is EnumDeclaration) {
        final enumName = declaration.name.lexeme;
        _log.info('Learning enum $enumName');
        _knownEnums.add(enumName);
      }
    }
  }

  String convert(String dartCode) {
    final parseResult = parseString(
      content: dartCode,
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );
    final compilationUnit = parseResult.unit;
    final output = StringBuffer();
    bool needsTimestampImport = false;
    final Set<String> referencedFreezedClasses = {};
    final Set<String> referencedEnums = {};
    final Map<String, String> importMap = {}; // Maps class name to import path

    // Parse imports to build a map of class names to their import paths
    for (final directive in compilationUnit.directives) {
      if (directive is ImportDirective) {
        final importPath = directive.uri.stringValue;
        if (importPath != null && !importPath.startsWith('package:')) {
          // This is a relative import (e.g., 'address.dart')
          // We'll need to check which classes from this file are used
          // For now, we'll store the import path and match it later
          final tsImportPath = _convertDartImportToTs(importPath);
          // Extract class name from file name (e.g., 'address.dart' -> 'Address')
          // This is a heuristic - we'll match it with actual class names later
          importMap[tsImportPath] = tsImportPath;
        }
      }
    }

    // Collect enum declarations to output after imports
    final List<EnumDeclaration> enumDeclarations = [];
    for (final declaration in compilationUnit.declarations) {
      if (declaration is EnumDeclaration) {
        enumDeclarations.add(declaration);
      }
    }

    // Collect freezed class information first
    final List<Map<String, dynamic>> freezedClasses = [];
    for (final declaration in compilationUnit.declarations) {
      if (declaration is! ClassDeclaration) continue;

      final isFreezed = declaration.metadata.any((m) => m.name.name == 'freezed');
      if (!isFreezed) continue;

      final className = declaration.name.lexeme;
      final factoryConstructors = declaration.members.whereType<ConstructorDeclaration>().where(
        (m) => m.factoryKeyword != null,
      );

      if (factoryConstructors.isEmpty) {
        throw Exception(
          'No factory constructors found for $className. Freezed classes should have at least one factory constructor.',
        );
      }

      final allFields = <String, String>{}; // Map to store unique fields across all constructors

      for (final constructor in factoryConstructors) {
        if (constructor.name?.lexeme == 'fromJson') {
          continue;
        }
        for (final param in constructor.parameters.parameters) {
          String originalName;
          TypeAnnotation? paramTypeAnnotation;

          if (param is DefaultFormalParameter) {
            originalName = param.name!.lexeme;
            paramTypeAnnotation = (param.parameter as SimpleFormalParameter).type;
          } else if (param is FieldFormalParameter) {
            originalName = param.name.lexeme;
            paramTypeAnnotation = param.type;
          } else if (param is SimpleFormalParameter) {
            originalName = param.name!.lexeme;
            paramTypeAnnotation = param.type;
          } else {
            continue; // Skip unsupported parameter types
          }

          if (paramTypeAnnotation == null) continue;

          var name = originalName;
          final type = paramTypeAnnotation.toSource();
          var finalTsType = _dartToTsType(type);

          // Track referenced freezed classes (including those inside generics)
          _extractReferencedFreezedClasses(type, className, referencedFreezedClasses);
          // Track referenced enums (including those inside generics)
          _extractReferencedEnums(type, referencedEnums);

          bool shouldIgnore = false;

          // Process JsonKey annotation
          for (final annotation in param.metadata) {
            if (annotation.name.name == 'JsonKey' && annotation.arguments != null) {
              String? jsonKeyName;

              for (final arg in annotation.arguments!.arguments) {
                if (arg is NamedExpression) {
                  final argName = arg.name.label.name;
                  if (argName == 'name' && arg.expression is StringLiteral) {
                    jsonKeyName = (arg.expression as StringLiteral).stringValue;
                  } else if (argName == 'ignore' && arg.expression is BooleanLiteral) {
                    shouldIgnore = (arg.expression as BooleanLiteral).value;
                  }
                }
              }

              if (jsonKeyName != null) {
                name = jsonKeyName;
              }
            }
          }

          if (shouldIgnore) continue;

          if (finalTsType.contains('Timestamp')) {
            needsTimestampImport = true;
          }

          final isNullable = type.endsWith('?');
          allFields[name] = '$finalTsType${isNullable ? ' | null' : ''}';
        }
      }

      freezedClasses.add({'className': className, 'fields': allFields});
    }

    // Collect all imports and sort them according to Biome's default order:
    // 1. External packages (e.g., 'firebase/firestore')
    // 2. Relative imports (e.g., './address.ts')
    // Within each group, sorted alphabetically
    final List<String> externalImports = [];
    final List<String> relativeImports = [];

    // Add Timestamp import if needed
    if (needsTimestampImport) {
      externalImports.add('import type { Timestamp } from "firebase-admin/firestore";');
    }

    // Generate imports for referenced freezed classes (only if not defined in current file)
    final Set<String> localFreezedClassNames = freezedClasses.map((c) => c['className'] as String).toSet();
    for (final referencedClass in referencedFreezedClasses) {
      // Skip if class is defined in the current file
      if (localFreezedClassNames.contains(referencedClass)) {
        continue;
      }

      // Find the import path for this class
      String? importPath;

      // First, try to find a matching relative import
      for (final directive in compilationUnit.directives) {
        if (directive is ImportDirective) {
          final dartImportPath = directive.uri.stringValue;
          if (dartImportPath != null && !dartImportPath.startsWith('package:')) {
            // Relative import: Convert Dart import path to TypeScript import path
            importPath = _convertDartImportToTs(dartImportPath);
            break; // Use the first relative import found
          }
        }
      }

      // If no relative import found, try to find a matching package import
      if (importPath == null) {
        final expectedFileName = _classNameToFileName(referencedClass);
        for (final directive in compilationUnit.directives) {
          if (directive is ImportDirective) {
            final dartImportPath = directive.uri.stringValue;
            if (dartImportPath != null && dartImportPath.startsWith('package:')) {
              // Package import: Extract file name and check if it matches the class name
              final fileName = _extractFileNameFromPackageImport(dartImportPath);
              if (fileName != null && fileName == expectedFileName) {
                importPath = _convertDartImportToTs(fileName);
                break; // Use the matching package import
              }
            }
          }
        }
      }

      // If still no match found, use the first package import as fallback
      if (importPath == null) {
        for (final directive in compilationUnit.directives) {
          if (directive is ImportDirective) {
            final dartImportPath = directive.uri.stringValue;
            if (dartImportPath != null && dartImportPath.startsWith('package:')) {
              // Check if it's an ignored package
              final tempParts = dartImportPath.substring(8).split('/');
              if (tempParts.isNotEmpty && _ignoredPackages.contains(tempParts.first)) {
                continue;
              }

              final fileName = _extractFileNameFromPackageImport(dartImportPath);
              if (fileName != null) {
                importPath = _convertDartImportToTs(fileName);
                break; // Use the first valid package import as fallback
              }
            }
          }
        }
      }

      // If still no import found but we know this class exists, generate import based on file name pattern
      if (importPath == null && _knownFreezedClasses.contains(referencedClass)) {
        final expectedFileName = _classNameToFileName(referencedClass);
        importPath = _convertDartImportToTs(expectedFileName);
      }

      if (importPath != null) {
        relativeImports.add('import type { $referencedClass } from "$importPath";');
      }
    }

    // Generate imports for referenced enums (only if not defined in current file)
    final Set<String> localEnumNames = enumDeclarations.map((e) => e.name.lexeme).toSet();
    for (final referencedEnum in referencedEnums) {
      // Skip if enum is defined in the current file
      if (localEnumNames.contains(referencedEnum)) {
        continue;
      }

      // Find the import path for this enum
      String? importPath;

      // First, try to find a matching relative import
      for (final directive in compilationUnit.directives) {
        if (directive is ImportDirective) {
          final dartImportPath = directive.uri.stringValue;
          if (dartImportPath != null && !dartImportPath.startsWith('package:')) {
            // Relative import: Convert Dart import path to TypeScript import path
            importPath = _convertDartImportToTs(dartImportPath);
            break; // Use the first relative import found
          }
        }
      }

      // If no relative import found, try to find a matching package import
      if (importPath == null) {
        final expectedFileName = _classNameToFileName(referencedEnum);
        for (final directive in compilationUnit.directives) {
          if (directive is ImportDirective) {
            final dartImportPath = directive.uri.stringValue;
            if (dartImportPath != null && dartImportPath.startsWith('package:')) {
              // Package import: Extract file name and check if it matches the enum name
              final fileName = _extractFileNameFromPackageImport(dartImportPath);
              if (fileName != null && fileName == expectedFileName) {
                importPath = _convertDartImportToTs(fileName);
                break; // Use the matching package import
              }
            }
          }
        }
      }

      // If still no match found, use the first package import as fallback
      if (importPath == null) {
        for (final directive in compilationUnit.directives) {
          if (directive is ImportDirective) {
            final dartImportPath = directive.uri.stringValue;
            if (dartImportPath != null && dartImportPath.startsWith('package:')) {
              // Check if it's an ignored package
              final tempParts = dartImportPath.substring(8).split('/');
              if (tempParts.isNotEmpty && _ignoredPackages.contains(tempParts.first)) {
                continue;
              }

              final fileName = _extractFileNameFromPackageImport(dartImportPath);
              if (fileName != null) {
                importPath = _convertDartImportToTs(fileName);
                break; // Use the first valid package import as fallback
              }
            }
          }
        }
      }

      // If still no import found but we know this enum exists, generate import based on file name pattern
      if (importPath == null && _knownEnums.contains(referencedEnum)) {
        final expectedFileName = _classNameToFileName(referencedEnum);
        importPath = _convertDartImportToTs(expectedFileName);
      }

      if (importPath != null) {
        relativeImports.add('import type { $referencedEnum } from "$importPath";');
      }
    }

    // Sort imports alphabetically within each group
    externalImports.sort();
    relativeImports.sort();

    // Output imports in Biome's default order: external first, then relative
    for (final import in externalImports) {
      output.writeln(import);
    }
    for (final import in relativeImports) {
      output.writeln(import);
    }

    // Add blank line if there are relative imports (to separate from content) or if we have enums to output
    if (relativeImports.isNotEmpty || enumDeclarations.isNotEmpty) {
      output.writeln('');
    }

    // Output enum declarations (sorted alphabetically)
    final sortedEnums = List<EnumDeclaration>.from(enumDeclarations)
      ..sort((a, b) => a.name.lexeme.compareTo(b.name.lexeme));
    for (int i = 0; i < sortedEnums.length; i++) {
      if (i > 0) {
        output.writeln(''); // Add blank line between multiple enums
      }
      final enumDeclaration = sortedEnums[i];
      final enumName = enumDeclaration.name.lexeme;
      output.writeln('export enum $enumName {');
      for (final enumConstant in enumDeclaration.constants) {
        final constantName = enumConstant.name.lexeme;
        output.writeln('  $constantName = "$constantName",');
      }
      output.writeln('}');
    }

    // Add blank line between enums and freezed classes if both exist
    if (enumDeclarations.isNotEmpty && freezedClasses.isNotEmpty) {
      output.writeln('');
    }

    // Output freezed class declarations (sorted alphabetically)
    final sortedFreezedClasses = List<Map<String, dynamic>>.from(freezedClasses)
      ..sort((a, b) => (a['className'] as String).compareTo(b['className'] as String));
    for (int i = 0; i < sortedFreezedClasses.length; i++) {
      if (i > 0) {
        output.writeln(''); // Add blank line between multiple interfaces
      }
      final classInfo = sortedFreezedClasses[i];
      final className = classInfo['className'] as String;
      final allFields = classInfo['fields'] as Map<String, String>;
      output.writeln('export interface $className {');
      allFields.forEach((name, type) {
        output.writeln('  $name: $type;');
      });
      output.writeln('}');
    }

    return '${output.toString().trim()}\n';
  }

  /// Generates clean Dart documentation (no freezed parts: no @freezed, part,
  /// with, fromJson) for shared models. Output is suitable for ```dart blocks.
  String convertToDartDoc(String dartCode) {
    final parseResult = parseString(
      content: dartCode,
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );
    final compilationUnit = parseResult.unit;
    final output = StringBuffer();
    final Set<String> referencedFreezedClasses = {};
    final Set<String> referencedEnums = {};
    final List<String> dartImports = [];

    final List<EnumDeclaration> enumDeclarations = [];
    for (final declaration in compilationUnit.declarations) {
      if (declaration is EnumDeclaration) {
        enumDeclarations.add(declaration);
      }
    }

    final List<Map<String, dynamic>> freezedClasses = [];
    for (final declaration in compilationUnit.declarations) {
      if (declaration is! ClassDeclaration) continue;
      final isFreezed = declaration.metadata.any((m) => m.name.name == 'freezed');
      if (!isFreezed) continue;

      final className = declaration.name.lexeme;
      final factoryConstructors = declaration.members.whereType<ConstructorDeclaration>().where(
        (m) => m.factoryKeyword != null,
      );

      if (factoryConstructors.isEmpty) continue;

      final allFields = <String, Map<String, dynamic>>{};

      for (final constructor in factoryConstructors) {
        if (constructor.name?.lexeme == 'fromJson') continue;
        for (final param in constructor.parameters.parameters) {
          String? name;
          TypeAnnotation? typeAnnotation;
          bool isRequired = false;

          if (param is DefaultFormalParameter) {
            final inner = param.parameter;
            if (inner is SimpleFormalParameter) {
              name = inner.name?.lexeme;
              typeAnnotation = inner.type;
            } else if (inner is FieldFormalParameter) {
              name = inner.name.lexeme;
              typeAnnotation = inner.type;
            }
            isRequired = false;
          } else if (param is FieldFormalParameter) {
            name = param.name.lexeme;
            typeAnnotation = param.type;
            isRequired = param.requiredKeyword != null;
          } else if (param is SimpleFormalParameter) {
            name = param.name?.lexeme;
            typeAnnotation = param.type;
            isRequired = param.requiredKeyword != null;
          }
          if (name == null || typeAnnotation == null) continue;

          bool shouldIgnore = false;
          for (final annotation in param.metadata) {
            if (annotation.name.name == 'JsonKey' && annotation.arguments != null) {
              for (final arg in annotation.arguments!.arguments) {
                if (arg is NamedExpression && arg.name.label.name == 'ignore') {
                  if (arg.expression is BooleanLiteral) {
                    shouldIgnore = (arg.expression as BooleanLiteral).value;
                  }
                  break;
                }
              }
            }
          }
          if (shouldIgnore) continue;

          final dartType = typeAnnotation.toSource();
          _extractReferencedFreezedClasses(dartType, className, referencedFreezedClasses);
          _extractReferencedEnums(dartType, referencedEnums);

          if (allFields.containsKey(name)) continue;
          allFields[name] = {'name': name, 'dartType': dartType, 'required': isRequired};
        }
      }

      freezedClasses.add({'className': className, 'fields': allFields.values.toList()});
    }

    final localClassNames = freezedClasses.map((c) => c['className'] as String).toSet();
    final localEnumNames = enumDeclarations.map((e) => e.name.lexeme).toSet();

    void addDartImport(String dartPath) {
      if (dartPath.isEmpty || dartPath.startsWith('package:')) return;
      final p = dartPath.endsWith('.dart') ? dartPath : '$dartPath.dart';
      if (!dartImports.contains(p)) dartImports.add(p);
    }

    for (final ref in referencedFreezedClasses) {
      if (localClassNames.contains(ref)) continue;
      final path = _resolveDartImportPath(compilationUnit, ref, true);
      if (path != null) addDartImport(path);
    }
    for (final ref in referencedEnums) {
      if (localEnumNames.contains(ref)) continue;
      final path = _resolveDartImportPath(compilationUnit, ref, false);
      if (path != null) addDartImport(path);
    }
    dartImports.sort();

    for (final p in dartImports) {
      output.writeln("import '$p';");
    }
    if (dartImports.isNotEmpty && (enumDeclarations.isNotEmpty || freezedClasses.isNotEmpty)) {
      output.writeln('');
    }

    final sortedEnums = List<EnumDeclaration>.from(enumDeclarations)
      ..sort((a, b) => a.name.lexeme.compareTo(b.name.lexeme));
    for (var i = 0; i < sortedEnums.length; i++) {
      if (i > 0) output.writeln('');
      final e = sortedEnums[i];
      final names = e.constants.map((c) => c.name.lexeme).join(', ');
      output.writeln('enum ${e.name.lexeme} { $names }');
    }

    if (sortedEnums.isNotEmpty && freezedClasses.isNotEmpty) output.writeln('');

    final sortedClasses = List<Map<String, dynamic>>.from(freezedClasses)
      ..sort((a, b) => (a['className'] as String).compareTo(b['className'] as String));
    for (var i = 0; i < sortedClasses.length; i++) {
      if (i > 0) output.writeln('');
      final info = sortedClasses[i];
      final className = info['className'] as String;
      final fields = info['fields'] as List<Map<String, dynamic>>;
      output.writeln('class $className {');
      for (final f in fields) {
        output.writeln('  final ${f['dartType']} ${f['name']};');
      }
      output.writeln('');
      final params = fields
          .map((f) {
            final req = f['required'] as bool;
            return req ? 'required this.${f['name']}' : 'this.${f['name']}';
          })
          .join(', ');
      output.writeln('  const $className({ $params });');
      output.writeln('}');
    }

    return '${output.toString().trim()}\n';
  }

  String? _resolveDartImportPath(CompilationUnit compilationUnit, String symbolName, bool _) {
    final expectedFile = _classNameToFileName(symbolName);
    for (final d in compilationUnit.directives) {
      if (d is! ImportDirective) continue;
      final uri = d.uri.stringValue;
      if (uri == null) continue;
      if (!uri.startsWith('package:')) {
        if (uri == expectedFile || uri.endsWith('/$expectedFile')) return expectedFile;
        if (uri.endsWith('.dart')) return uri;
        return '$uri.dart';
      }
      if (_ignoredPackages.any((p) => uri.startsWith('package:$p/'))) continue;
      final fn = _extractFileNameFromPackageImport(uri);
      if (fn != null && fn == expectedFile) return fn;
    }
    if (_knownFreezedClasses.contains(symbolName) || _knownEnums.contains(symbolName)) {
      return expectedFile;
    }
    return null;
  }

  void _extractReferencedFreezedClasses(String type, String currentClassName, Set<String> referencedClasses) {
    // Remove nullable marker
    final baseType = type.endsWith('?') ? type.substring(0, type.length - 1) : type;

    // Check if it's a generic type (e.g., List<RecipeShort>)
    if (baseType.startsWith('List<')) {
      final innerType = baseType.substring(5, baseType.length - 1);
      _extractReferencedFreezedClasses(innerType, currentClassName, referencedClasses);
    } else if (baseType.startsWith('Map<')) {
      // For Map<K, V>, extract both key and value types
      final innerPart = baseType.substring(4, baseType.length - 1);
      final commaIndex = innerPart.indexOf(',');
      if (commaIndex != -1) {
        final keyType = innerPart.substring(0, commaIndex).trim();
        final valueType = innerPart.substring(commaIndex + 1).trim();
        _extractReferencedFreezedClasses(keyType, currentClassName, referencedClasses);
        _extractReferencedFreezedClasses(valueType, currentClassName, referencedClasses);
      }
    } else {
      // Check if this type is a known freezed class
      if (_knownFreezedClasses.contains(baseType) && baseType != currentClassName) {
        referencedClasses.add(baseType);
      }
    }
  }

  void _extractReferencedEnums(String type, Set<String> referencedEnums) {
    // Remove nullable marker
    final baseType = type.endsWith('?') ? type.substring(0, type.length - 1) : type;

    // Check if it's a generic type (e.g., List<ThemeType>)
    if (baseType.startsWith('List<')) {
      final innerType = baseType.substring(5, baseType.length - 1);
      _extractReferencedEnums(innerType, referencedEnums);
    } else if (baseType.startsWith('Map<')) {
      // For Map<K, V>, extract both key and value types
      final innerPart = baseType.substring(4, baseType.length - 1);
      final commaIndex = innerPart.indexOf(',');
      if (commaIndex != -1) {
        final keyType = innerPart.substring(0, commaIndex).trim();
        final valueType = innerPart.substring(commaIndex + 1).trim();
        _extractReferencedEnums(keyType, referencedEnums);
        _extractReferencedEnums(valueType, referencedEnums);
      }
    } else {
      // Check if this type is a known enum
      if (_knownEnums.contains(baseType)) {
        referencedEnums.add(baseType);
      }
    }
  }

  String _classNameToFileName(String className) {
    // Convert class name to snake_case file name
    // e.g., 'RecipeShort' -> 'recipe_short.dart'
    final buffer = StringBuffer();
    for (int i = 0; i < className.length; i++) {
      final char = className[i];
      if (char == char.toUpperCase() && i > 0) {
        buffer.write('_');
      }
      buffer.write(char.toLowerCase());
    }
    return '${buffer.toString()}.dart';
  }

  String? _extractFileNameFromPackageImport(String packageImport) {
    // Extract file name from package import
    // e.g., 'package:snapandsavor/sharedModels/recipe_short.dart' -> 'recipe_short.dart'
    if (packageImport.startsWith('package:')) {
      final path = packageImport.substring(8); // Remove 'package:' prefix
      final parts = path.split('/');
      if (parts.isNotEmpty) {
        final fileName = parts.last;
        if (fileName.endsWith('.dart')) {
          return fileName;
        }
      }
    }
    return null;
  }

  String _convertDartImportToTs(String dartImport) {
    // Convert 'address.dart' to './address'
    if (dartImport.endsWith('.dart')) {
      return './${dartImport.substring(0, dartImport.length - 5)}';
    }
    return './$dartImport';
  }

  String _dartToTsType(String dartType) {
    if (dartType.endsWith('?')) {
      dartType = dartType.substring(0, dartType.length - 1);
    }

    switch (dartType) {
      case 'String':
        return 'string';
      case 'int':
      case 'double':
      case 'num':
        return 'number';
      case 'bool':
        return 'boolean';
      case 'DateTime':
        return 'Timestamp';
      case 'dynamic':
      case 'Object':
        return 'any';
      default:
        if (_knownFreezedClasses.contains(dartType)) {
          return dartType;
        }
        if (_knownEnums.contains(dartType)) {
          return dartType;
        }
        if (dartType.startsWith('List<')) {
          final innerType = dartType.substring(5, dartType.length - 1);
          return '${_dartToTsType(innerType)}[]';
        }
        if (dartType.startsWith('Map<')) {
          // Extract key and value types from Map<KeyType, ValueType>
          final innerPart = dartType.substring(4, dartType.length - 1);
          final commaIndex = innerPart.indexOf(',');
          if (commaIndex != -1) {
            final valueType = innerPart.substring(commaIndex + 1).trim();
            final convertedValueType = _dartToTsType(valueType);
            // For now, assume all map keys are strings (most common case)
            return '{ [key: string]: $convertedValueType }';
          }
          return '{ [key: string]: any }'; // Fallback if parsing fails
        }
        return dartType; // For custom types, assume they exist in TS
    }
  }
}
