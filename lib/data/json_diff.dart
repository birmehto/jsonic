enum DiffType { same, added, removed, modified }

class DiffNode {
  const DiffNode({
    required this.key,
    required this.displayKey,
    required this.leftValue,
    required this.rightValue,
    required this.type,
    required this.children,
    required this.path,
    required this.depth,
  });
  final String key;
  final String displayKey;
  final dynamic leftValue;
  final dynamic rightValue;
  final DiffType type;
  final List<DiffNode> children;
  final String path;
  final int depth;

  bool get isExpandable => children.isNotEmpty;

  String get label {
    switch (type) {
      case DiffType.same:
        return '';
      case DiffType.added:
        return 'added';
      case DiffType.removed:
        return 'removed';
      case DiffType.modified:
        return 'modified';
    }
  }
}

class JsonDiffer {
  static DiffNode diff(
    dynamic left,
    dynamic right, {
    String key = '',
    String displayKey = '',
    String parentPath = '',
    int depth = 0,
  }) {
    final path = parentPath.isEmpty
        ? '\$$key'
        : displayKey.startsWith('[')
        ? '$parentPath$displayKey'
        : '$parentPath.$key';

    if (left is Map && right is Map) {
      final allKeys = {...left.keys, ...right.keys};
      final children = <DiffNode>[];
      for (final k in allKeys) {
        final leftHas = left.containsKey(k);
        final rightHas = right.containsKey(k);

        if (leftHas && rightHas) {
          children.add(
            diff(
              left[k],
              right[k],
              key: k.toString(),
              displayKey: k.toString(),
              parentPath: path,
              depth: depth + 1,
            ),
          );
        } else if (leftHas && !rightHas) {
          children.add(
            _leafNode(
              k.toString(),
              left[k],
              null,
              DiffType.removed,
              path,
              depth + 1,
            ),
          );
        } else {
          children.add(
            _leafNode(
              k.toString(),
              null,
              right[k],
              DiffType.added,
              path,
              depth + 1,
            ),
          );
        }
      }
      final type = children.every((c) => c.type == DiffType.same)
          ? DiffType.same
          : DiffType.modified;
      return DiffNode(
        key: key,
        displayKey: displayKey,
        leftValue: left,
        rightValue: right,
        type: type,
        children: children,
        path: path,
        depth: depth,
      );
    }

    if (left is List && right is List) {
      final maxLen = left.length > right.length ? left.length : right.length;
      final children = <DiffNode>[];
      for (var i = 0; i < maxLen; i++) {
        if (i < left.length && i < right.length) {
          children.add(
            diff(
              left[i],
              right[i],
              key: i.toString(),
              displayKey: '[$i]',
              parentPath: path,
              depth: depth + 1,
            ),
          );
        } else if (i < left.length) {
          children.add(
            _leafNode(
              '[$i]',
              left[i],
              null,
              DiffType.removed,
              path,
              depth + 1,
              key: i.toString(),
            ),
          );
        } else {
          children.add(
            _leafNode(
              '[$i]',
              null,
              right[i],
              DiffType.added,
              path,
              depth + 1,
              key: i.toString(),
            ),
          );
        }
      }
      final type = children.every((c) => c.type == DiffType.same)
          ? DiffType.same
          : DiffType.modified;
      return DiffNode(
        key: key,
        displayKey: displayKey,
        leftValue: left,
        rightValue: right,
        type: type,
        children: children,
        path: path,
        depth: depth,
      );
    }

    final type = _valuesEqual(left, right) ? DiffType.same : DiffType.modified;
    return DiffNode(
      key: key,
      displayKey: displayKey,
      leftValue: left,
      rightValue: right,
      type: type,
      children: [],
      path: path,
      depth: depth,
    );
  }

  static DiffNode _leafNode(
    String displayKey,
    dynamic left,
    dynamic right,
    DiffType type,
    String parentPath,
    int depth, {
    String? key,
  }) {
    return DiffNode(
      key: key ?? displayKey,
      displayKey: displayKey,
      leftValue: left,
      rightValue: right,
      type: type,
      children: [],
      path: parentPath.isEmpty ? '\$$displayKey' : '$parentPath.$displayKey',
      depth: depth,
    );
  }

  static bool _valuesEqual(dynamic a, dynamic b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    if (a is num && b is num) return a == b;
    return a.toString() == b.toString();
  }
}

List<DiffNode> flattenDiffNodes(List<DiffNode> nodes, Set<String> expanded) {
  final visible = <DiffNode>[];
  for (final node in nodes) {
    visible.add(node);
    if (node.isExpandable && expanded.contains(node.path)) {
      visible.addAll(flattenDiffNodes(node.children, expanded));
    }
  }
  return visible;
}

int countDiffChanges(DiffNode node) {
  var count = 0;
  if (node.type != DiffType.same) count++;
  for (final child in node.children) {
    count += countDiffChanges(child);
  }
  return count;
}
