class JsonPathResult {
  JsonPathResult({required this.values, required this.paths, this.error});
  final List<dynamic> values;
  final List<String> paths;
  final String? error;

  bool get isSuccess => error == null;
}

class JsonPathQuery {
  static JsonPathResult evaluate(String expression, dynamic root) {
    try {
      if (!expression.startsWith('\$')) {
        return JsonPathResult(
          values: [],
          paths: [],
          error: 'Expression must start with \$',
        );
      }

      final expr = expression.substring(1);
      final results = _evaluate(expr, root, '\$');
      return JsonPathResult(values: results.$1, paths: results.$2);
    } catch (e) {
      return JsonPathResult(
        values: [],
        paths: [],
        error: 'Error evaluating path: $e',
      );
    }
  }

  static (List<dynamic>, List<String>) _evaluate(
    String expr,
    dynamic current,
    String currentPath,
  ) {
    if (expr.isEmpty) {
      return ([current], [currentPath]);
    }

    if (expr.startsWith('..')) {
      return _deepScan('.${expr.substring(2)}', current, currentPath);
    }

    if (expr.startsWith('.')) {
      final rest = expr.substring(1);
      if (rest.startsWith('*')) {
        final remaining = rest.substring(1);
        final allValues = <dynamic>[];
        final allPaths = <String>[];
        if (current is Map) {
          for (final entry in current.entries) {
            final (v, p) = _evaluate(
              remaining,
              entry.value,
              '$currentPath.${entry.key}',
            );
            allValues.addAll(v);
            allPaths.addAll(p);
          }
        } else if (current is List) {
          for (var i = 0; i < current.length; i++) {
            final (v, p) = _evaluate(
              remaining,
              current[i],
              '$currentPath[$i]',
            );
            allValues.addAll(v);
            allPaths.addAll(p);
          }
        }
        return (allValues, allPaths);
      }
      final key = _parseBracket(rest) ?? _parseKey(rest);
      if (key == null) return ([], []);
      final remaining = _remainingAfterKey(rest, key);
      if (current is Map && current.containsKey(key)) {
        return _evaluate(remaining, current[key], '$currentPath.$key');
      }
      return ([], []);
    }

    if (expr.startsWith('[')) {
      final close = expr.indexOf(']');
      if (close < 0) return ([], []);
      final content = expr.substring(1, close);
      final remaining = expr.substring(close + 1);

      if (content == '*') {
        final allValues = <dynamic>[];
        final allPaths = <String>[];
        if (current is Map) {
          for (final entry in current.entries) {
            final (v, p) = _evaluate(
              remaining,
              entry.value,
              '$currentPath.${entry.key}',
            );
            allValues.addAll(v);
            allPaths.addAll(p);
          }
        } else if (current is List) {
          for (var i = 0; i < current.length; i++) {
            final (v, p) = _evaluate(remaining, current[i], '$currentPath[$i]');
            allValues.addAll(v);
            allPaths.addAll(p);
          }
        }
        return (allValues, allPaths);
      }

      if (content.startsWith('?') && content.contains('@')) {
        return _evaluateFilter(content, current, currentPath, remaining);
      }

      final isQuoted = (content.startsWith("'") && content.endsWith("'")) ||
          (content.startsWith('"') && content.endsWith('"'));
      if (isQuoted) {
        final key = content.substring(1, content.length - 1);
        if (current is Map && current.containsKey(key)) {
          final itemPath = "$currentPath['$key']";
          return _evaluate(remaining, current[key], itemPath);
        }
        return ([], []);
      }

      final index = int.tryParse(content);
      if (index != null &&
          current is List &&
          index >= 0 &&
          index < current.length) {
        final itemPath = '$currentPath[$index]';
        return _evaluate(remaining, current[index], itemPath);
      }

      return ([], []);
    }

    if (expr.startsWith('*')) {
      final remaining = expr.substring(1);
      final allValues = <dynamic>[];
      final allPaths = <String>[];
      if (current is Map) {
        for (final entry in current.entries) {
          final (v, p) = _evaluate(
            remaining,
            entry.value,
            '$currentPath.${entry.key}',
          );
          allValues.addAll(v);
          allPaths.addAll(p);
        }
      } else if (current is List) {
        for (var i = 0; i < current.length; i++) {
          final (v, p) = _evaluate(remaining, current[i], '$currentPath[$i]');
          allValues.addAll(v);
          allPaths.addAll(p);
        }
      }
      return (allValues, allPaths);
    }

    return ([], []);
  }

  static (List<dynamic>, List<String>) _deepScan(
    String expr,
    dynamic current,
    String currentPath,
  ) {
    final results = <dynamic>[];
    final paths = <String>[];

    void walk(dynamic node, String path) {
      final (v, p) = _evaluate(expr, node, path);
      results.addAll(v);
      paths.addAll(p);

      if (node is Map) {
        for (final entry in node.entries) {
          walk(entry.value, '$path.${entry.key}');
        }
      } else if (node is List) {
        for (var i = 0; i < node.length; i++) {
          walk(node[i], '$path[$i]');
        }
      }
    }

    walk(current, currentPath);
    return (results, paths);
  }

  static (List<dynamic>, List<String>) _evaluateFilter(
    String content,
    dynamic current,
    String currentPath,
    String remaining,
  ) {
    final results = <dynamic>[];
    final paths = <String>[];

    final items = current is Map
        ? current.entries.toList()
        : current is List
        ? current
        : <dynamic>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final itemValue = current is Map
          ? item.value
          : current is List
          ? current[i]
          : null;
      final itemPath = current is Map
          ? '$currentPath.${item.key}'
          : '$currentPath[$i]';

      if (_matchesFilter(content, itemValue)) {
        final (v, p) = _evaluate(remaining, itemValue, itemPath);
        results.addAll(v);
        paths.addAll(p);
      }
    }

    return (results, paths);
  }

  static bool _matchesFilter(String content, dynamic value) {
    final match = RegExp(
      r"@\.(\w+)\s*(==|!=|<|>|<=|>=)\s*'?([^']+)'?",
    ).firstMatch(content);
    if (match == null) {
      final hasMatch = RegExp(r'@\.(\w+)').firstMatch(content);
      if (hasMatch != null && value is Map) {
        return value.containsKey(hasMatch.group(1));
      }
      return false;
    }

    final key = match.group(1);
    final op = match.group(2);
    final expected = match.group(3)?.trim();

    if (value is! Map) return false;
    final actual = value[key];
    if (actual == null) return false;

    switch (op) {
      case '==':
        return actual.toString() == expected;
      case '!=':
        return actual.toString() != expected;
      case '>':
        return (num.tryParse(actual.toString()) ?? 0) >
            (num.tryParse(expected ?? '0') ?? 0);
      case '<':
        return (num.tryParse(actual.toString()) ?? 0) <
            (num.tryParse(expected ?? '0') ?? 0);
      case '>=':
        return (num.tryParse(actual.toString()) ?? 0) >=
            (num.tryParse(expected ?? '0') ?? 0);
      case '<=':
        return (num.tryParse(actual.toString()) ?? 0) <=
            (num.tryParse(expected ?? '0') ?? 0);
    }
    return false;
  }

  static String? _parseBracket(String s) {
    if (s.startsWith("['")) {
      final close = s.indexOf("']");
      if (close < 0) return null;
      return s.substring(2, close);
    }
    return null;
  }

  static String? _parseKey(String s) {
    final match = RegExp(r'^(\w+)').firstMatch(s);
    return match?.group(1);
  }

  static String _remainingAfterKey(String s, String key) {
    if (s.startsWith("['")) {
      return s.substring(key.length + 4);
    }
    return s.substring(key.length);
  }
}

List<String> findJsonPathNodes(String expression, List<dynamic> roots) {
  if (!expression.startsWith('\$')) return [];
  final results = <String>[];
  for (final root in roots) {
    final result = JsonPathQuery.evaluate(expression, root);
    results.addAll(result.paths);
  }
  return results;
}
