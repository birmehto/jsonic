import 'package:flutter_test/flutter_test.dart';

import 'package:jsonic/data/json_path.dart';

void main() {
  final testData = {
    'store': {
      'name': 'Bookstore',
      'books': [
        {'title': 'Dune', 'price': 12.99},
        {'title': '1984', 'price': 9.99},
      ],
      'open': true,
    },
    'employees': 5,
  };

  group('JsonPathQuery.evaluate', () {
    test('root access returns entire document', () {
      final result = JsonPathQuery.evaluate(r'$', testData);
      expect(result.isSuccess, true);
      expect(result.values.length, 1);
      expect(result.values.first, testData);
    });

    test('simple key access with dot notation', () {
      final result = JsonPathQuery.evaluate(r'$.employees', testData);
      expect(result.isSuccess, true);
      expect(result.values.first, 5);
      expect(result.values.length, 1);
    });

    test('nested key access', () {
      final result = JsonPathQuery.evaluate(r'$.store.name', testData);
      expect(result.isSuccess, true);
      expect(result.values.first, 'Bookstore');
    });

    test('array index access', () {
      final result = JsonPathQuery.evaluate(r'$.store.books[0]', testData);
      expect(result.isSuccess, true);
      final book = result.values.first as Map;
      expect(book['title'], 'Dune');
    });

    test('wildcard on array', () {
      final result = JsonPathQuery.evaluate(
        r'$.store.books[*].title',
        testData,
      );
      expect(result.isSuccess, true);
      expect(result.values, ['Dune', '1984']);
    });

    test('wildcard on map', () {
      final data = {'a': 1, 'b': 2};
      final result = JsonPathQuery.evaluate(r'$.*', data);
      expect(result.isSuccess, true);
      expect(result.values.length, 2);
      expect(result.values, containsAll([1, 2]));
    });

    test('deep scan finds nested values', () {
      final result = JsonPathQuery.evaluate(r'$..title', testData);
      expect(result.isSuccess, true);
      expect(result.values, ['Dune', '1984']);
    });

    test('deep scan at root', () {
      final data = {
        'a': {
          'b': {'c': 1},
        },
      };
      final result = JsonPathQuery.evaluate(r'$..c', data);
      expect(result.isSuccess, true);
      expect(result.values.first, 1);
    });

    test('bracket notation for key access', () {
      final result = JsonPathQuery.evaluate(r"$['store']['name']", testData);
      expect(result.isSuccess, true);
      expect(result.values.first, 'Bookstore');
    });

    test('expression must start with dollar sign', () {
      final result = JsonPathQuery.evaluate('.store', testData);
      expect(result.isSuccess, false);
      expect(result.error, 'Expression must start with \$');
    });

    test('non-existent key returns empty results', () {
      final result = JsonPathQuery.evaluate(r'$.nonexistent', testData);
      expect(result.isSuccess, true);
      expect(result.values, isEmpty);
    });

    test('out of bounds index returns empty results', () {
      final result = JsonPathQuery.evaluate(r'$.store.books[99]', testData);
      expect(result.isSuccess, true);
      expect(result.values, isEmpty);
    });

    test('malformed bracket expression returns empty', () {
      final result = JsonPathQuery.evaluate(r'$.store[', testData);
      expect(result.isSuccess, true);
      expect(result.values, isEmpty);
    });

    test('filter with equality', () {
      final data = {
        'items': [
          {'type': 'book', 'qty': 5},
          {'type': 'pen', 'qty': 3},
        ],
      };
      final result = JsonPathQuery.evaluate(r"$.items[?@.type=='book']", data);
      expect(result.isSuccess, true);
      expect(result.values.length, 1);
      final item = result.values.first as Map;
      expect(item['type'], 'book');
    });

    test('filter with comparison', () {
      final data = {
        'items': [
          {'name': 'A', 'price': 10},
          {'name': 'B', 'price': 20},
          {'name': 'C', 'price': 30},
        ],
      };
      final result = JsonPathQuery.evaluate(r'$.items[?@.price>15]', data);
      expect(result.isSuccess, true);
      expect(result.values.length, 2);
    });

    test('filter with existence check', () {
      final data = {
        'items': [
          {'name': 'A', 'price': 10},
          {'name': 'B'},
        ],
      };
      final result = JsonPathQuery.evaluate(r'$.items[?@.price]', data);
      expect(result.isSuccess, true);
      expect(result.values.length, 1);
    });

    test('star wildcard without key', () {
      final data = {'x': 10, 'y': 20};
      final result = JsonPathQuery.evaluate(r'$.*', data);
      expect(result.values.length, 2);
    });
  });

  group('findJsonPathNodes', () {
    test('returns paths for matching expression', () {
      final roots = [
        {'a': 1, 'b': 2},
        {'a': 3, 'b': 4},
      ];
      final paths = findJsonPathNodes(r'$.a', roots);
      expect(paths.length, 2);
    });

    test('returns empty for expression not starting with dollar', () {
      final result = findJsonPathNodes('.a', [
        {'a': 1},
      ]);
      expect(result, isEmpty);
    });
  });
}
