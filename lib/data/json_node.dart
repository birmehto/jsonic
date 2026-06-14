enum JsonNodeType { object, array, string, number, boolean, null_ }

class JsonNode {
  const JsonNode({
    required this.key,
    required this.displayKey,
    required this.value,
    required this.type,
    required this.children,
    required this.path,
    required this.depth,
    this.index = 0,
  });
  final String key;
  final String displayKey;
  final dynamic value;
  final JsonNodeType type;
  final List<JsonNode> children;
  final String path;
  final int depth;
  final int index;

  bool get isExpandable =>
      type == JsonNodeType.object || type == JsonNodeType.array;

  int get childCount => children.length;

  String get formattedValue {
    switch (type) {
      case JsonNodeType.null_:
        return 'null';
      case JsonNodeType.string:
        return '"$value"';
      case JsonNodeType.number:
        final v = value as num;
        return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();
      case JsonNodeType.boolean:
        return value.toString();
      case JsonNodeType.object:
        return '{${childCount > 0 ? '...' : ''}}';
      case JsonNodeType.array:
        return '[${childCount > 0 ? '...' : ''}]';
    }
  }

  String get summary {
    if (type == JsonNodeType.object) return '$childCount properties';
    if (type == JsonNodeType.array) return '$childCount items';
    return formattedValue;
  }

  bool matchesSearch(String query) {
    if (query.isEmpty) return false;
    final q = query.toLowerCase();
    if (key.toLowerCase().contains(q)) return true;
    if (type == JsonNodeType.string &&
        value.toString().toLowerCase().contains(q)) {
      return true;
    }
    if (type == JsonNodeType.number &&
        value.toString().toLowerCase().contains(q)) {
      return true;
    }
    return false;
  }
}

JsonNode parseJson(
  String key,
  String displayKey,
  dynamic json,
  String parentPath,
  int depth, {
  int index = 0,
}) {
  final isArrayItem = displayKey.startsWith('[');
  final path = parentPath.isEmpty
      ? '\$$key'
      : isArrayItem
      ? '$parentPath$displayKey'
      : '$parentPath.$key';

  if (json is Map) {
    final children = json.entries.map((e) {
      final idx = e.key.hashCode;
      return parseJson(
        e.key.toString(),
        e.key.toString(),
        e.value,
        path,
        depth + 1,
        index: idx,
      );
    }).toList();
    return JsonNode(
      key: key,
      displayKey: displayKey,
      value: json,
      type: JsonNodeType.object,
      children: children,
      path: path,
      depth: depth,
    );
  } else if (json is List) {
    final children = <JsonNode>[];
    for (var i = 0; i < json.length; i++) {
      children.add(
        parseJson(i.toString(), '[$i]', json[i], path, depth + 1, index: i),
      );
    }
    return JsonNode(
      key: key,
      displayKey: displayKey,
      value: json,
      type: JsonNodeType.array,
      children: children,
      path: path,
      depth: depth,
    );
  } else if (json is String) {
    return JsonNode(
      key: key,
      displayKey: displayKey,
      value: json,
      type: JsonNodeType.string,
      children: [],
      path: path,
      depth: depth,
    );
  } else if (json is num) {
    return JsonNode(
      key: key,
      displayKey: displayKey,
      value: json,
      type: JsonNodeType.number,
      children: [],
      path: path,
      depth: depth,
    );
  } else if (json is bool) {
    return JsonNode(
      key: key,
      displayKey: displayKey,
      value: json,
      type: JsonNodeType.boolean,
      children: [],
      path: path,
      depth: depth,
    );
  } else {
    return JsonNode(
      key: key,
      displayKey: displayKey,
      value: null,
      type: JsonNodeType.null_,
      children: [],
      path: path,
      depth: depth,
    );
  }
}

List<JsonNode> flattenVisible(List<JsonNode> nodes, Set<String> expandedPaths) {
  final visible = <JsonNode>[];
  for (final node in nodes) {
    visible.add(node);
    if (node.isExpandable && expandedPaths.contains(node.path)) {
      visible.addAll(flattenVisible(node.children, expandedPaths));
    }
  }
  return visible;
}
