import 'dart:convert';

class JsonExport {
  static String toCsv(dynamic json) {
    if (json is! List || json.isEmpty) return '';
    final items = json.whereType<Map>().toList();
    if (items.isEmpty) return '';

    final keys = <String>{};
    for (final item in items) {
      keys.addAll(item.keys.cast<String>());
    }
    final keyList = keys.toList();
    final buf = StringBuffer();
    buf.writeln(keyList.map((k) => _escapeCsv(k)).join(','));
    for (final item in items) {
      buf.writeln(keyList.map((k) => _escapeCsv(_valStr(item[k]))).join(','));
    }
    return buf.toString();
  }

  static String _escapeCsv(String s) {
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String _valStr(dynamic v) {
    if (v == null) return '';
    if (v is String) return v;
    return v.toString();
  }

  static String generateDartModel(String json, String className) {
    final parsed = jsonDecode(json);
    if (parsed is! Map) return '// Input must be a JSON object';
    return _generateClass(className, parsed);
  }

  static String _generateClass(String name, Map map, {String indent = ''}) {
    final buf = StringBuffer();
    buf.writeln('${indent}class $name {');
    final fields = <String, String>{};

    for (final entry in map.entries) {
      final key = entry.key.toString();
      final val = entry.value;
      final dartType = _dartType(val, key);
      final safeKey = _safeName(key);
      fields[key] = dartType;
      buf.writeln('$indent  final $dartType $safeKey;');
    }

    buf.writeln();
    buf.writeln('$indent  $name({');
    for (final key in fields.keys) {
      buf.writeln('$indent    required this.${_safeName(key)},');
    }
    buf.writeln('$indent  });');
    buf.writeln();

    buf.writeln('$indent  factory $name.fromJson(Map<String, dynamic> json) {');
    buf.writeln('$indent    return $name(');
    for (final key in fields.keys) {
      final type = fields[key]!;
      final safe = _safeName(key);
      if (type.startsWith('List<')) {
        final inner = type.substring(5, type.length - 1);
        buf.writeln(
          '$indent      $safe: (json[\'$key\'] as List)'
          '.map((e) => ${_fromJsonExpr(inner, 'e')}).toList(),',
        );
      } else if (type.startsWith('Map<String,')) {
        // skip complex nested maps for simplicity
        buf.writeln('$indent      $safe: json[\'$key\'] as $type,');
      } else if (type == 'dynamic') {
        buf.writeln('$indent      $safe: json[\'$key\'],');
      } else if (type.startsWith('List<')) {
        buf.writeln(
          '$indent      $safe: (json[\'$key\'] as List)'
          '.map((e) => e as $type).toList(),',
        );
      } else if (_isCustomType(type)) {
        buf.writeln(
          '$indent      $safe: $type.fromJson(json[\'$key\'] as Map<String, dynamic>),',
        );
      } else if (type.contains('?')) {
        buf.writeln('$indent      $safe: json[\'$key\'] as $type,');
      } else {
        buf.writeln('$indent      $safe: json[\'$key\'] as $type,');
      }
    }
    buf.writeln('$indent    );');
    buf.writeln('$indent  }');
    buf.writeln();

    buf.writeln('$indent  Map<String, dynamic> toJson() => {');
    for (final key in fields.keys) {
      final safe = _safeName(key);
      buf.writeln("$indent    '$key': $safe,");
    }
    buf.writeln('$indent  };');
    buf.writeln('$indent}');
    return buf.toString();
  }

  static String _dartType(dynamic val, String key) {
    if (val == null) return 'dynamic';
    if (val is int) return 'int';
    if (val is double) return 'double';
    if (val is bool) return 'bool';
    if (val is String) return 'String';
    if (val is List) {
      if (val.isEmpty) return 'List<dynamic>';
      final inner = _dartType(val.first, key);
      return 'List<$inner>';
    }
    if (val is Map) {
      return _toPascal(key);
    }
    return 'dynamic';
  }

  static bool _isCustomType(String type) {
    return ![
      'int',
      'double',
      'num',
      'String',
      'bool',
      'dynamic',
      'List<int>',
      'List<double>',
      'List<num>',
      'List<String>',
      'List<bool>',
      'List<dynamic>',
    ].contains(type);
  }

  static String _fromJsonExpr(String type, String expr) {
    if (_isCustomType(type)) {
      return '$type.fromJson($expr as Map<String, dynamic>)';
    }
    return '$expr as $type';
  }

  static String _safeName(String s) {
    if (s == 'class' ||
        s == 'import' ||
        s == 'export' ||
        s == 'const' ||
        s == 'var' ||
        s == 'final' ||
        s == 'new' ||
        s == 'type') {
      return '\$$s';
    }
    return s.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
  }

  static String _toPascal(String s) {
    return s
        .split(RegExp(r'[^a-zA-Z0-9]'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
        .join();
  }
}

class JsonTransform {
  static Map<String, dynamic> flatten(
    Map map, {
    String prefix = '',
    String sep = '.',
  }) {
    final result = <String, dynamic>{};
    void walk(dynamic val, String path) {
      if (val is Map) {
        for (final entry in val.entries) {
          walk(
            entry.value,
            path.isEmpty ? entry.key.toString() : '$path$sep${entry.key}',
          );
        }
      } else if (val is List) {
        for (var i = 0; i < val.length; i++) {
          walk(val[i], '$path$sep$i');
        }
      } else {
        result[path] = val;
      }
    }

    walk(map, prefix);
    return result;
  }

  static dynamic unflatten(Map<String, dynamic> flat, {String sep = '.'}) {
    final root = <String, dynamic>{};
    for (final entry in flat.entries) {
      final parts = entry.key.split(sep);
      var current = root;
      for (var i = 0; i < parts.length - 1; i++) {
        final part = parts[i];
        final isIndex = int.tryParse(part) != null;
        current[part] =
            current[part] ?? (isIndex ? <dynamic>[] : <String, dynamic>{});
        final next = current[part];
        if (next is List) {
          final idx = int.parse(part);
          while (next.length <= idx) {
            next.add(null);
          }
          current = <String, dynamic>{};
          next[idx] = current;
        } else if (next is Map) {
          current = next as Map<String, dynamic>;
        }
      }
      final last = parts.last;
      current[last] = entry.value;
    }
    return root;
  }

  static String? decodeJwt(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final normalized = _base64UrlDecode(parts[1]);
      final decoded = utf8.decode(base64.decode(normalized));
      final parsed = jsonDecode(decoded);
      return const JsonEncoder.withIndent('  ').convert(parsed);
    } catch (_) {
      return null;
    }
  }

  static String base64Encode(String input) {
    return base64Url.encode(utf8.encode(input));
  }

  static String base64Decode(String input) {
    try {
      return utf8.decode(base64Url.decode(input));
    } catch (_) {
      try {
        return utf8.decode(base64.decode(input));
      } catch (_) {
        return 'Invalid Base64';
      }
    }
  }

  static String _base64UrlDecode(String s) {
    final normalized = s.replaceAll('-', '+').replaceAll('_', '/');
    switch (normalized.length % 4) {
      case 2:
        return '$normalized==';
      case 3:
        return '$normalized=';
      default:
        return normalized;
    }
  }
}
