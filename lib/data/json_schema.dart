class SchemaError {
  const SchemaError({required this.path, required this.message});
  final String path;
  final String message;
}

class JsonSchemaValidator {
  static List<SchemaError> validate(dynamic schema, dynamic data) {
    if (schema is! Map) return [];
    return _validateNode(schema, data, '\$');
  }

  static List<SchemaError> _validateNode(
    dynamic schema,
    dynamic data,
    String path,
  ) {
    final errors = <SchemaError>[];

    if (schema is! Map) return errors;

    // type validation
    if (schema.containsKey('type')) {
      final typeError = _checkType(schema['type'] as String, data, path);
      if (typeError != null) {
        errors.add(typeError);
        return errors;
      }
    }

    // enum validation
    if (schema.containsKey('enum')) {
      final enumValues = schema['enum'] as List;
      if (!enumValues.any((e) => _valuesEqual(e, data))) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must be one of: ${enumValues.join(', ')}',
          ),
        );
      }
    }

    if (data is Map) {
      // properties validation
      if (schema.containsKey('properties')) {
        final properties = schema['properties'] as Map;
        for (final key in properties.keys) {
          final propPath = '$path.$key';
          if (data.containsKey(key)) {
            errors.addAll(_validateNode(properties[key], data[key], propPath));
          }
        }
      }

      // required validation
      if (schema.containsKey('required')) {
        final required = schema['required'] as List;
        for (final key in required) {
          if (!data.containsKey(key)) {
            errors.add(
              SchemaError(
                path: '$path.$key',
                message: 'Required property "$key" is missing',
              ),
            );
          }
        }
      }

      // additionalProperties
      if (schema.containsKey('additionalProperties') &&
          schema['additionalProperties'] == false &&
          schema.containsKey('properties')) {
        final allowed = (schema['properties'] as Map).keys.toSet();
        for (final key in data.keys) {
          if (!allowed.contains(key)) {
            errors.add(
              SchemaError(
                path: '$path.$key',
                message: 'Additional property "$key" is not allowed',
              ),
            );
          }
        }
      }
    }

    if (data is List) {
      // items validation
      if (schema.containsKey('items')) {
        final itemsSchema = schema['items'];
        for (var i = 0; i < data.length; i++) {
          errors.addAll(_validateNode(itemsSchema, data[i], '$path[$i]'));
        }
      }

      // minItems / maxItems
      if (schema.containsKey('minItems') &&
          data.length < (schema['minItems'] as num).toInt()) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Array must have at least ${schema['minItems']} items',
          ),
        );
      }
      if (schema.containsKey('maxItems') &&
          data.length > (schema['maxItems'] as num).toInt()) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Array must have at most ${schema['maxItems']} items',
          ),
        );
      }
    }

    if (data is String) {
      if (schema.containsKey('minLength') &&
          data.length < (schema['minLength'] as num).toInt()) {
        errors.add(
          SchemaError(
            path: path,
            message:
                'String must be at least ${schema['minLength']} characters',
          ),
        );
      }
      if (schema.containsKey('maxLength') &&
          data.length > (schema['maxLength'] as num).toInt()) {
        errors.add(
          SchemaError(
            path: path,
            message: 'String must be at most ${schema['maxLength']} characters',
          ),
        );
      }
      if (schema.containsKey('pattern')) {
        final regex = RegExp(schema['pattern'] as String);
        if (!regex.hasMatch(data)) {
          errors.add(
            SchemaError(
              path: path,
              message: 'String must match pattern: ${schema['pattern']}',
            ),
          );
        }
      }
    }

    if (data is num) {
      if (schema.containsKey('minimum') && data < (schema['minimum'] as num)) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must be >= ${schema['minimum']}',
          ),
        );
      }
      if (schema.containsKey('maximum') && data > (schema['maximum'] as num)) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must be <= ${schema['maximum']}',
          ),
        );
      }
      if (schema.containsKey('exclusiveMinimum') &&
          data <= (schema['exclusiveMinimum'] as num)) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must be > ${schema['exclusiveMinimum']}',
          ),
        );
      }
      if (schema.containsKey('exclusiveMaximum') &&
          data >= (schema['exclusiveMaximum'] as num)) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must be < ${schema['exclusiveMaximum']}',
          ),
        );
      }
    }

    // allOf, anyOf, oneOf
    if (schema.containsKey('allOf')) {
      for (final subSchema in schema['allOf'] as List) {
        errors.addAll(_validateNode(subSchema, data, path));
      }
    }
    if (schema.containsKey('anyOf')) {
      final subSchemas = schema['anyOf'] as List;
      if (!subSchemas.any((s) => _validateNode(s, data, path).isEmpty)) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must match at least one schema in anyOf',
          ),
        );
      }
    }
    if (schema.containsKey('oneOf')) {
      final subSchemas = schema['oneOf'] as List;
      final matchCount = subSchemas
          .where((s) => _validateNode(s, data, path).isEmpty)
          .length;
      if (matchCount != 1) {
        errors.add(
          SchemaError(
            path: path,
            message: 'Value must match exactly one schema in oneOf',
          ),
        );
      }
    }

    return errors;
  }

  static SchemaError? _checkType(String type, dynamic data, String path) {
    switch (type) {
      case 'string':
        if (data is! String) {
          return SchemaError(
            path: path,
            message: 'Expected string, got ${data.runtimeType}',
          );
        }
      case 'number':
        if (data is! num) {
          return SchemaError(
            path: path,
            message: 'Expected number, got ${data.runtimeType}',
          );
        }
      case 'integer':
        if (data is! int || data is double) {
          return SchemaError(
            path: path,
            message: 'Expected integer, got ${data.runtimeType}',
          );
        }
      case 'boolean':
        if (data is! bool) {
          return SchemaError(
            path: path,
            message: 'Expected boolean, got ${data.runtimeType}',
          );
        }
      case 'array':
        if (data is! List) {
          return SchemaError(
            path: path,
            message: 'Expected array, got ${data.runtimeType}',
          );
        }
      case 'object':
        if (data is! Map) {
          return SchemaError(
            path: path,
            message: 'Expected object, got ${data.runtimeType}',
          );
        }
      case 'null':
        if (data != null) {
          return SchemaError(path: path, message: 'Expected null');
        }
    }
    return null;
  }

  static bool _valuesEqual(dynamic a, dynamic b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return a.toString() == b.toString();
  }
}
