import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jsonic/data/json_export.dart';

void main() {
  group('JsonExport.toCsv', () {
    test('converts list of maps to CSV', () {
      final data = [
        {'name': 'Alice', 'age': 30},
        {'name': 'Bob', 'age': 25},
      ];
      final csv = JsonExport.toCsv(data);
      final lines = csv.trim().split('\n');
      expect(lines.length, 3);
      expect(lines[0].split(','), containsAll(['name', 'age']));
      expect(lines[1].split(','), containsAll(['30', 'Alice']));
      expect(lines[2].split(','), containsAll(['25', 'Bob']));
    });

    test('returns empty string for empty list', () {
      expect(JsonExport.toCsv([]), '');
    });

    test('returns empty string for non-list input', () {
      expect(JsonExport.toCsv('not a list'), '');
      expect(JsonExport.toCsv({'a': 1}), '');
    });

    test('skips non-map items in list', () {
      final data = [
        {'name': 'Alice'},
        'not a map',
        42,
      ];
      final csv = JsonExport.toCsv(data);
      expect(csv.trim(), 'name\nAlice');
    });

    test('escapes commas and quotes in values', () {
      final data = [
        {'name': 'Smith, John', 'note': 'He said "hello"'},
      ];
      final csv = JsonExport.toCsv(data);
      expect(csv, contains('"Smith, John"'));
      expect(csv, contains('"He said ""hello"""'));
    });

    test('handles null values as empty', () {
      final data = [
        {'name': 'Alice', 'age': null},
      ];
      final csv = JsonExport.toCsv(data);
      expect(csv, contains('name'));
      expect(csv, contains('age'));
      expect(csv, contains('Alice'));
    });

    test('collects all keys across all items', () {
      final data = [
        {'a': 1},
        {'b': 2},
      ];
      final csv = JsonExport.toCsv(data);
      final lines = csv.trim().split('\n');
      expect(lines[0], contains('a'));
      expect(lines[0], contains('b'));
    });
  });

  group('JsonExport.generateDartModel', () {
    test('generates class from simple JSON object', () {
      final result = JsonExport.generateDartModel(
        '{"name": "Alice", "age": 30}',
        'Person',
      );
      expect(result, contains('class Person {'));
      expect(result, contains('final String name;'));
      expect(result, contains('final int age;'));
      expect(result, contains('factory Person.fromJson'));
      expect(result, contains('Map<String, dynamic> toJson()'));
    });

    test('handles boolean fields', () {
      final result = JsonExport.generateDartModel('{"active": true}', 'Config');
      expect(result, contains('final bool active;'));
    });

    test('handles null fields as dynamic', () {
      final result = JsonExport.generateDartModel('{"maybe": null}', 'Test');
      expect(result, contains('final dynamic maybe;'));
    });

    test('handles nested object as custom type', () {
      final result = JsonExport.generateDartModel(
        '{"child": {"name": "Alice"}}',
        'Parent',
      );
      expect(result, contains('final Child child;'));
      expect(result, contains('Child.fromJson'));
    });

    test('handles list fields', () {
      final result = JsonExport.generateDartModel(
        '{"items": [1, 2, 3]}',
        'Data',
      );
      expect(result, contains('final List<int> items;'));
    });

    test('handles empty list', () {
      final result = JsonExport.generateDartModel('{"items": []}', 'Data');
      expect(result, contains('final List<dynamic> items;'));
    });

    test('handles double fields', () {
      final result = JsonExport.generateDartModel('{"price": 9.99}', 'Product');
      expect(result, contains('final double price;'));
    });

    test('returns error for non-object JSON', () {
      final result = JsonExport.generateDartModel('[1, 2, 3]', 'Test');
      expect(result, '// Input must be a JSON object');
    });

    test('generates valid constructor', () {
      final result = JsonExport.generateDartModel(
        '{"name": "Alice", "active": true}',
        'Person',
      );
      expect(result, contains('Person({'));
      expect(result, contains('required this.name,'));
      expect(result, contains('required this.active,'));
    });

    test('escapes Dart reserved words', () {
      final result = JsonExport.generateDartModel(
        '{"class": "math", "import": "data"}',
        'Reserved',
      );
      expect(result, contains('final String \$class;'));
      expect(result, contains('final String \$import;'));
    });
  });

  group('JsonTransform.flatten', () {
    test('flattens nested map with dot separator', () {
      final input = {
        'a': {'b': 1, 'c': 2},
        'd': 3,
      };
      final flat = JsonTransform.flatten(input);
      expect(flat, {'a.b': 1, 'a.c': 2, 'd': 3});
    });

    test('flattens with custom separator', () {
      final input = {
        'a': {'b': 1},
      };
      final flat = JsonTransform.flatten(input, sep: '/');
      expect(flat, {'a/b': 1});
    });

    test('flattens empty map', () {
      final flat = JsonTransform.flatten(<String, dynamic>{});
      expect(flat, isEmpty);
    });

    test('handles arrays by using index', () {
      final input = {
        'items': ['a', 'b'],
      };
      final flat = JsonTransform.flatten(input);
      expect(flat, {'items.0': 'a', 'items.1': 'b'});
    });
  });

  group('JsonTransform.unflatten', () {
    test('restores nested map from flattened keys', () {
      final flat = {'a.b': 1, 'a.c': 2, 'd': 3};
      final result = JsonTransform.unflatten(flat);
      expect(result, {
        'a': {'b': 1, 'c': 2},
        'd': 3,
      });
    });

    test('unflatten is inverse of flatten', () {
      final original = {
        'x': {'y': 10, 'z': 20},
        'w': 30,
      };
      final flat = JsonTransform.flatten(original);
      final restored = JsonTransform.unflatten(flat);
      expect(restored, original);
    });

    test('handles empty map', () {
      final result = JsonTransform.unflatten(<String, dynamic>{});
      expect(result, isEmpty);
    });
  });

  group('JsonTransform.decodeJwt', () {
    test('decodes a valid JWT payload', () {
      // Header: {"alg":"HS256","typ":"JWT"}
      // Payload: {"sub":"123","name":"Alice","admin":true}
      // These are base64url-encoded JSON
      final header = _b64UrlEncode('{"alg":"HS256","typ":"JWT"}');
      final payload = _b64UrlEncode(
        '{"sub":"123","name":"Alice","admin":true}',
      );
      final token = '$header.$payload.signature';
      final decoded = JsonTransform.decodeJwt(token);
      expect(decoded, isNotNull);
      expect(decoded, contains('"sub": "123"'));
      expect(decoded, contains('"name": "Alice"'));
      expect(decoded, contains('"admin": true'));
    });

    test('returns null for invalid JWT', () {
      expect(JsonTransform.decodeJwt('invalid'), isNull);
      expect(JsonTransform.decodeJwt('a.b'), isNull);
      expect(JsonTransform.decodeJwt(''), isNull);
    });
  });

  group('JsonTransform.base64', () {
    test('base64Encode and base64Decode are inverse', () {
      const input = 'Hello, World!';
      final encoded = JsonTransform.base64Encode(input);
      final decoded = JsonTransform.base64Decode(encoded);
      expect(decoded, input);
    });

    test('base64Decode handles standard base64', () {
      const encoded = 'SGVsbG8='; // "Hello" in standard base64
      final decoded = JsonTransform.base64Decode(encoded);
      expect(decoded, 'Hello');
    });

    test('base64Decode handles invalid input', () {
      expect(JsonTransform.base64Decode('!!!'), 'Invalid Base64');
    });
  });
}

String _b64UrlEncode(String s) {
  final bytes = utf8.encode(s);
  return base64Url.encode(bytes).replaceAll('=', '');
}
