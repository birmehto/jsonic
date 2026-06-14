import 'package:flutter_test/flutter_test.dart';
import 'package:jsonic/data/json_diff.dart';

void main() {
  group('DiffNode', () {
    test('creates a leaf node', () {
      const node = DiffNode(
        key: 'name',
        displayKey: 'name',
        leftValue: 'Alice',
        rightValue: 'Bob',
        type: DiffType.modified,
        children: [],
        path: '\$.name',
        depth: 1,
      );
      expect(node.key, 'name');
      expect(node.displayKey, 'name');
      expect(node.leftValue, 'Alice');
      expect(node.rightValue, 'Bob');
      expect(node.type, DiffType.modified);
      expect(node.isExpandable, false);
      expect(node.label, 'modified');
    });

    test('isExpandable returns true when children exist', () {
      const child = DiffNode(
        key: 'nested',
        displayKey: 'nested',
        leftValue: null,
        rightValue: null,
        type: DiffType.same,
        children: [],
        path: '\$.obj.nested',
        depth: 2,
      );
      const parent = DiffNode(
        key: 'obj',
        displayKey: 'obj',
        leftValue: {'nested': null},
        rightValue: {'nested': null},
        type: DiffType.same,
        children: [child],
        path: '\$.obj',
        depth: 1,
      );
      expect(parent.isExpandable, true);
    });

    test('label returns correct string for each DiffType', () {
      for (final entry in [
        (DiffType.same, ''),
        (DiffType.added, 'added'),
        (DiffType.removed, 'removed'),
        (DiffType.modified, 'modified'),
      ]) {
        final node = DiffNode(
          key: 'k',
          displayKey: 'k',
          leftValue: null,
          rightValue: null,
          type: entry.$1,
          children: [],
          path: '\$.k',
          depth: 1,
        );
        expect(node.label, entry.$2);
      }
    });
  });

  group('JsonDiffer.diff', () {
    test('identical maps produce DiffType.same', () {
      final left = {'a': 1, 'b': 'hello'};
      final right = {'a': 1, 'b': 'hello'};
      final result = JsonDiffer.diff(left, right);
      expect(result.type, DiffType.same);
      expect(result.children.length, 2);
      expect(result.children.every((c) => c.type == DiffType.same), true);
    });

    test('added key in right map', () {
      final left = {'a': 1};
      final right = {'a': 1, 'b': 2};
      final result = JsonDiffer.diff(left, right);
      expect(result.type, DiffType.modified);
      final added = result.children.firstWhere((c) => c.type == DiffType.added);
      expect(added.key, 'b');
      expect(added.rightValue, 2);
      expect(added.leftValue, null);
    });

    test('removed key from left map', () {
      final left = {'a': 1, 'b': 2};
      final right = {'a': 1};
      final result = JsonDiffer.diff(left, right);
      expect(result.type, DiffType.modified);
      final removed = result.children.firstWhere(
        (c) => c.type == DiffType.removed,
      );
      expect(removed.key, 'b');
      expect(removed.leftValue, 2);
      expect(removed.rightValue, null);
    });

    test('modified value in map', () {
      final left = {'a': 1};
      final right = {'a': 2};
      final result = JsonDiffer.diff(left, right);
      expect(result.type, DiffType.modified);
      final modified = result.children.firstWhere(
        (c) => c.type == DiffType.modified,
      );
      expect(modified.key, 'a');
      expect(modified.leftValue, 1);
      expect(modified.rightValue, 2);
    });

    test('nested maps are compared recursively', () {
      final left = {
        'outer': {'inner': 1},
      };
      final right = {
        'outer': {'inner': 2},
      };
      final result = JsonDiffer.diff(left, right);
      expect(result.type, DiffType.modified);
      final outer = result.children.firstWhere((c) => c.key == 'outer');
      expect(outer.type, DiffType.modified);
      expect(outer.children.length, 1);
      expect(outer.children.first.type, DiffType.modified);
    });

    test('identical lists produce DiffType.same', () {
      final left = [1, 2, 3];
      final right = [1, 2, 3];
      final result = JsonDiffer.diff(left, right);
      expect(result.type, DiffType.same);
    });

    test('added item in list', () {
      final left = [1, 2];
      final right = [1, 2, 3];
      final result = JsonDiffer.diff(left, right);
      final added = result.children.firstWhere((c) => c.type == DiffType.added);
      expect(added.key, '2');
      expect(added.rightValue, 3);
    });

    test('removed item from list', () {
      final left = [1, 2, 3];
      final right = [1, 2];
      final result = JsonDiffer.diff(left, right);
      final removed = result.children.firstWhere(
        (c) => c.type == DiffType.removed,
      );
      expect(removed.key, '2');
      expect(removed.leftValue, 3);
    });

    test('modified item in list', () {
      final left = [1, 2, 3];
      final right = [1, 99, 3];
      final result = JsonDiffer.diff(left, right);
      final modified = result.children.firstWhere(
        (c) => c.type == DiffType.modified,
      );
      expect(modified.key, '1');
      expect(modified.leftValue, 2);
      expect(modified.rightValue, 99);
    });

    test('primitive values are compared', () {
      expect(JsonDiffer.diff(1, 1).type, DiffType.same);
      expect(JsonDiffer.diff(1, 2).type, DiffType.modified);
      expect(JsonDiffer.diff('a', 'a').type, DiffType.same);
      expect(JsonDiffer.diff('a', 'b').type, DiffType.modified);
      expect(JsonDiffer.diff(true, true).type, DiffType.same);
      expect(JsonDiffer.diff(true, false).type, DiffType.modified);
      expect(JsonDiffer.diff(null, null).type, DiffType.same);
      expect(JsonDiffer.diff(1, null).type, DiffType.modified);
    });

    test('null vs null is same', () {
      expect(JsonDiffer.diff(null, null).type, DiffType.same);
    });

    test('num equality handles int vs double', () {
      expect(JsonDiffer.diff(1, 1.0).type, DiffType.same);
      expect(JsonDiffer.diff(1, 1.5).type, DiffType.modified);
    });

    test('mixed map and non-map fallback to primitive comparison', () {
      final result = JsonDiffer.diff({'a': 1}, [1, 2]);
      expect(result.type, DiffType.modified);
    });
  });

  group('flattenDiffNodes', () {
    test('returns all nodes when no expanded paths', () {
      const child = DiffNode(
        key: 'b',
        displayKey: 'b',
        leftValue: 1,
        rightValue: 1,
        type: DiffType.same,
        children: [],
        path: '\$.a.b',
        depth: 2,
      );
      const parent = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: {'b': 1},
        rightValue: {'b': 1},
        type: DiffType.same,
        children: [child],
        path: '\$.a',
        depth: 1,
      );
      final visible = flattenDiffNodes([parent], {});
      expect(visible.length, 1);
      expect(visible.first.key, 'a');
    });

    test('includes children when path is expanded', () {
      const child = DiffNode(
        key: 'b',
        displayKey: 'b',
        leftValue: 1,
        rightValue: 2,
        type: DiffType.modified,
        children: [],
        path: '\$.a.b',
        depth: 2,
      );
      const parent = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: {'b': 1},
        rightValue: {'b': 2},
        type: DiffType.modified,
        children: [child],
        path: '\$.a',
        depth: 1,
      );
      final visible = flattenDiffNodes([parent], {'\$.a'});
      expect(visible.length, 2);
      expect(visible[0].key, 'a');
      expect(visible[1].key, 'b');
    });

    test('handles nested expansion', () {
      const grandchild = DiffNode(
        key: 'c',
        displayKey: 'c',
        leftValue: 1,
        rightValue: 1,
        type: DiffType.same,
        children: [],
        path: '\$.a.b.c',
        depth: 3,
      );
      const child = DiffNode(
        key: 'b',
        displayKey: 'b',
        leftValue: {'c': 1},
        rightValue: {'c': 1},
        type: DiffType.same,
        children: [grandchild],
        path: '\$.a.b',
        depth: 2,
      );
      const parent = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: {
          'b': {'c': 1},
        },
        rightValue: {
          'b': {'c': 1},
        },
        type: DiffType.same,
        children: [child],
        path: '\$.a',
        depth: 1,
      );
      final visible = flattenDiffNodes([parent], {'\$.a', '\$.a.b'});
      expect(visible.length, 3);
    });
  });

  group('countDiffChanges', () {
    test('returns 0 for unmodified node', () {
      const node = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: 1,
        rightValue: 1,
        type: DiffType.same,
        children: [],
        path: '\$.a',
        depth: 1,
      );
      expect(countDiffChanges(node), 0);
    });

    test('counts modified leaf', () {
      const node = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: 1,
        rightValue: 2,
        type: DiffType.modified,
        children: [],
        path: '\$.a',
        depth: 1,
      );
      expect(countDiffChanges(node), 1);
    });

    test('recursively counts children changes', () {
      const child1 = DiffNode(
        key: 'x',
        displayKey: 'x',
        leftValue: 1,
        rightValue: 2,
        type: DiffType.modified,
        children: [],
        path: '\$.a.x',
        depth: 2,
      );
      const child2 = DiffNode(
        key: 'y',
        displayKey: 'y',
        leftValue: 3,
        rightValue: 3,
        type: DiffType.same,
        children: [],
        path: '\$.a.y',
        depth: 2,
      );
      const parent = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: {'x': 1, 'y': 3},
        rightValue: {'x': 2, 'y': 3},
        type: DiffType.modified,
        children: [child1, child2],
        path: '\$.a',
        depth: 1,
      );
      // parent is modified + child1 is modified = 2
      expect(countDiffChanges(parent), 2);
    });

    test('counts added + removed items', () {
      const added = DiffNode(
        key: 'b',
        displayKey: 'b',
        leftValue: null,
        rightValue: 2,
        type: DiffType.added,
        children: [],
        path: '\$.b',
        depth: 2,
      );
      const removed = DiffNode(
        key: 'a',
        displayKey: 'a',
        leftValue: 1,
        rightValue: null,
        type: DiffType.removed,
        children: [],
        path: '\$.a',
        depth: 2,
      );
      // parent is modified, so count = 1 (parent) + 1 (added) + 1 (removed) = 3
      // But wait — the parent is modified due to children, but countDiffChanges
      // doesn't double-count children. Let me trace:
      // countDiffChanges(parent) = 1 (parent is modified)
      //   + countDiffChanges(added) = 1
      //   + countDiffChanges(removed) = 1
      // = 3

      // Actually, let's wrap them in a parent
      const parent = DiffNode(
        key: 'root',
        displayKey: 'root',
        leftValue: {'a': 1},
        rightValue: {'b': 2},
        type: DiffType.modified,
        children: [added, removed],
        path: '\$',
        depth: 1,
      );
      expect(countDiffChanges(parent), 3);
    });
  });
}
