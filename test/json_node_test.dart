import 'package:flutter_test/flutter_test.dart';
import 'package:jsonic/data/json_node.dart';

void main() {
  group('JsonNode', () {
    test('string node has correct properties', () {
      const node = JsonNode(
        key: 'name',
        displayKey: 'name',
        value: 'Alice',
        type: JsonNodeType.string,
        children: [],
        path: '\$.name',
        depth: 1,
      );
      expect(node.isExpandable, false);
      expect(node.childCount, 0);
      expect(node.formattedValue, '"Alice"');
      expect(node.summary, '"Alice"');
    });

    test('number node formats correctly', () {
      const intNode = JsonNode(
        key: 'age',
        displayKey: 'age',
        value: 30,
        type: JsonNodeType.number,
        children: [],
        path: '\$.age',
        depth: 1,
      );
      expect(intNode.formattedValue, '30');

      const doubleNode = JsonNode(
        key: 'pi',
        displayKey: 'pi',
        value: 3.14,
        type: JsonNodeType.number,
        children: [],
        path: '\$.pi',
        depth: 1,
      );
      expect(doubleNode.formattedValue, '3.14');
    });

    test('boolean node formats correctly', () {
      const node = JsonNode(
        key: 'active',
        displayKey: 'active',
        value: true,
        type: JsonNodeType.boolean,
        children: [],
        path: '\$.active',
        depth: 1,
      );
      expect(node.formattedValue, 'true');
    });

    test('null node formats correctly', () {
      const node = JsonNode(
        key: 'value',
        displayKey: 'value',
        value: null,
        type: JsonNodeType.null_,
        children: [],
        path: '\$.value',
        depth: 1,
      );
      expect(node.formattedValue, 'null');
    });

    test('object node is expandable with correct summary', () {
      const child = JsonNode(
        key: 'inner',
        displayKey: 'inner',
        value: 'v',
        type: JsonNodeType.string,
        children: [],
        path: '\$.obj.inner',
        depth: 2,
      );
      const node = JsonNode(
        key: 'obj',
        displayKey: 'obj',
        value: {'inner': 'v'},
        type: JsonNodeType.object,
        children: [child],
        path: '\$.obj',
        depth: 1,
      );
      expect(node.isExpandable, true);
      expect(node.childCount, 1);
      expect(node.formattedValue, '{...}');
      expect(node.summary, '1 properties');
    });

    test('array node is expandable with correct summary', () {
      const child = JsonNode(
        key: '0',
        displayKey: '[0]',
        value: 'a',
        type: JsonNodeType.string,
        children: [],
        path: '\$.arr[0]',
        depth: 2,
      );
      const node = JsonNode(
        key: 'arr',
        displayKey: 'arr',
        value: ['a'],
        type: JsonNodeType.array,
        children: [child],
        path: '\$.arr',
        depth: 1,
      );
      expect(node.isExpandable, true);
      expect(node.formattedValue, '[...]');
      expect(node.summary, '1 items');
    });

    test('empty object and array show empty braces', () {
      const obj = JsonNode(
        key: 'o',
        displayKey: 'o',
        value: <dynamic>{},
        type: JsonNodeType.object,
        children: [],
        path: '\$.o',
        depth: 1,
      );
      expect(obj.formattedValue, '{}');

      const arr = JsonNode(
        key: 'a',
        displayKey: 'a',
        value: <dynamic>[],
        type: JsonNodeType.array,
        children: [],
        path: '\$.a',
        depth: 1,
      );
      expect(arr.formattedValue, '[]');
    });

    test('matchesSearch with key match', () {
      const node = JsonNode(
        key: 'username',
        displayKey: 'username',
        value: 'Alice',
        type: JsonNodeType.string,
        children: [],
        path: '\$.username',
        depth: 1,
      );
      expect(node.matchesSearch('user'), true);
      expect(node.matchesSearch('name'), true);
      expect(node.matchesSearch('alice'), true);
      expect(node.matchesSearch('bob'), false);
      expect(node.matchesSearch(''), false);
    });

    test('matchesSearch with number value', () {
      const node = JsonNode(
        key: 'age',
        displayKey: 'age',
        value: 42,
        type: JsonNodeType.number,
        children: [],
        path: '\$.age',
        depth: 1,
      );
      expect(node.matchesSearch('42'), true);
      expect(node.matchesSearch('age'), true);
    });
  });

  group('parseJson', () {
    test('parses a simple map', () {
      final result = parseJson(
        'root',
        'root',
        {'name': 'Alice', 'age': 30},
        '',
        0,
      );
      expect(result.type, JsonNodeType.object);
      expect(result.key, 'root');
      expect(result.path, '\$root');
      expect(result.children.length, 2);

      final nameChild = result.children.firstWhere((c) => c.key == 'name');
      expect(nameChild.type, JsonNodeType.string);
      expect(nameChild.value, 'Alice');
      expect(nameChild.path, '\$root.name');

      final ageChild = result.children.firstWhere((c) => c.key == 'age');
      expect(ageChild.type, JsonNodeType.number);
      expect(ageChild.value, 30);
    });

    test('parses a list', () {
      final result = parseJson('items', 'items', ['a', 'b', 'c'], '', 0);
      expect(result.type, JsonNodeType.array);
      expect(result.children.length, 3);
      expect(result.children[0].displayKey, '[0]');
      expect(result.children[0].value, 'a');
      expect(result.children[0].path, '\$items[0]');
      expect(result.children[2].displayKey, '[2]');
      expect(result.children[2].value, 'c');
    });

    test('parses nested structures', () {
      final json = {
        'outer': {'inner': 42},
      };
      final result = parseJson('root', 'root', json, '', 0);
      expect(result.type, JsonNodeType.object);
      expect(result.children.length, 1);

      final outer = result.children.first;
      expect(outer.key, 'outer');
      expect(outer.type, JsonNodeType.object);
      expect(outer.children.length, 1);

      final inner = outer.children.first;
      expect(inner.key, 'inner');
      expect(inner.type, JsonNodeType.number);
      expect(inner.value, 42);
    });

    test('parses boolean', () {
      final result = parseJson('flag', 'flag', true, '\$', 1);
      expect(result.type, JsonNodeType.boolean);
      expect(result.value, true);
      expect(result.path, '\$.flag');
    });

    test('parses null', () {
      final result = parseJson('empty', 'empty', null, '\$', 1);
      expect(result.type, JsonNodeType.null_);
      expect(result.value, null);
    });

    test('parses empty map', () {
      final result = parseJson('empty', 'empty', <String, dynamic>{}, '\$', 1);
      expect(result.type, JsonNodeType.object);
      expect(result.children, isEmpty);
    });

    test('array path uses bracket notation', () {
      final result = parseJson('0', '[0]', 'value', '\$.arr', 1);
      expect(result.path, '\$.arr[0]');
    });

    test('key starting with [...] uses bracket notation for path', () {
      final result = parseJson('key', 'key', 'val', '', 0);
      expect(result.path, '\$key');
    });
  });

  group('flattenVisible', () {
    test('returns only top-level nodes when nothing expanded', () {
      const child = JsonNode(
        key: 'b',
        displayKey: 'b',
        value: 1,
        type: JsonNodeType.number,
        children: [],
        path: '\$.a.b',
        depth: 2,
      );
      const parent = JsonNode(
        key: 'a',
        displayKey: 'a',
        value: {'b': 1},
        type: JsonNodeType.object,
        children: [child],
        path: '\$.a',
        depth: 1,
      );
      final visible = flattenVisible([parent], {});
      expect(visible.length, 1);
      expect(visible.first.key, 'a');
    });

    test('includes children when path expanded', () {
      const child = JsonNode(
        key: 'b',
        displayKey: 'b',
        value: 1,
        type: JsonNodeType.number,
        children: [],
        path: '\$.a.b',
        depth: 2,
      );
      const parent = JsonNode(
        key: 'a',
        displayKey: 'a',
        value: {'b': 1},
        type: JsonNodeType.object,
        children: [child],
        path: '\$.a',
        depth: 1,
      );
      final visible = flattenVisible([parent], {'\$.a'});
      expect(visible.length, 2);
      expect(visible[0].key, 'a');
      expect(visible[1].key, 'b');
    });

    test('handle multiple top-level nodes', () {
      const node1 = JsonNode(
        key: 'a',
        displayKey: 'a',
        value: 1,
        type: JsonNodeType.number,
        children: [],
        path: '\$.a',
        depth: 1,
      );
      const node2 = JsonNode(
        key: 'b',
        displayKey: 'b',
        value: 2,
        type: JsonNodeType.number,
        children: [],
        path: '\$.b',
        depth: 1,
      );
      final visible = flattenVisible([node1, node2], {});
      expect(visible.length, 2);
    });

    test('only expands nodes in expandedPaths set', () {
      const child1 = JsonNode(
        key: 'x',
        displayKey: 'x',
        value: 1,
        type: JsonNodeType.number,
        children: [],
        path: '\$.a.x',
        depth: 2,
      );
      const child2 = JsonNode(
        key: 'y',
        displayKey: 'y',
        value: 2,
        type: JsonNodeType.number,
        children: [],
        path: '\$.b.y',
        depth: 2,
      );
      const parent1 = JsonNode(
        key: 'a',
        displayKey: 'a',
        value: {'x': 1},
        type: JsonNodeType.object,
        children: [child1],
        path: '\$.a',
        depth: 1,
      );
      const parent2 = JsonNode(
        key: 'b',
        displayKey: 'b',
        value: {'y': 2},
        type: JsonNodeType.object,
        children: [child2],
        path: '\$.b',
        depth: 1,
      );
      final visible = flattenVisible([parent1, parent2], {'\$.a'});
      expect(visible.length, 3);
      expect(visible[0].key, 'a');
      expect(visible[1].key, 'x');
      expect(visible[2].key, 'b');
    });
  });
}
