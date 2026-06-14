import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import '../data/json_node.dart';

final class _JsonToken extends Struct {
  @Int32()
  external int type;

  @Int64()
  external int start;

  @Int64()
  external int end;

  @Int64()
  external int parent;
}

class _TokenData {
  const _TokenData(this.type, this.start, this.end, this.parent);
  final int type;
  final int start;
  final int end;
  final int parent;
}

Uint32List _computeByteToIndexMap(String json) {
  final bytes = utf8.encode(json);
  final map = Uint32List(bytes.length + 1);
  int cu = 0;
  for (int b = 0; b < bytes.length; cu++) {
    map[b] = cu;
    final c = bytes[b];
    if (c < 0x80) {
      b += 1;
    } else if (c < 0xE0) {
      b += 2;
    } else if (c < 0xF0) {
      b += 3;
    } else {
      b += 4;
    }
  }
  map[bytes.length] = cu;
  return map;
}

typedef _TokenizeC =
    Int32 Function(
      Pointer<Utf8> json,
      Pointer<_JsonToken> tokens,
      Int32 maxTokens,
    );

typedef _TokenizeDart =
    int Function(Pointer<Utf8> json, Pointer<_JsonToken> tokens, int maxTokens);

final _TokenizeDart? _tokenize = () {
  final libPaths = [
    'libjsonic_native.so',
    'jsonic_native.dylib',
    'jsonic_native.dll',
  ];

  DynamicLibrary? lib;
  for (final path in libPaths) {
    try {
      lib = DynamicLibrary.open(path);
      debugPrint('[native] Loaded $path');
      break;
    } catch (e) {
      debugPrint('[native] Failed to load $path: $e');
    }
  }

  if (lib == null) {
    try {
      lib = DynamicLibrary.process();
      lib.lookupFunction<_TokenizeC, _TokenizeDart>('json_tokenize');
      debugPrint('[native] Using DynamicLibrary.process()');
    } catch (e) {
      debugPrint('[native] Native parser not available: $e');
      return null;
    }
  }

  try {
    return lib.lookupFunction<_TokenizeC, _TokenizeDart>('json_tokenize');
  } catch (e) {
    debugPrint('[native] Failed to lookup json_tokenize: $e');
    return null;
  }
}();

bool get isNativeAvailable => _tokenize != null;

int _estimateTokens(String json) {
  int count = 2;
  for (int i = 0; i < json.length; i++) {
    final c = json.codeUnitAt(i);
    if (c == 0x7b ||
        c == 0x7d ||
        c == 0x5b ||
        c == 0x5d ||
        c == 0x22 ||
        c == 0x2c) {
      count++;
    }
  }
  return count;
}

String _unescape(String s) {
  if (!s.contains('\\')) return s;
  final buf = StringBuffer();
  int i = 0;
  while (i < s.length) {
    if (s[i] == '\\' && i + 1 < s.length) {
      switch (s[i + 1]) {
        case '"':
          buf.write('"');
          break;
        case '\\':
          buf.write('\\');
          break;
        case '/':
          buf.write('/');
          break;
        case 'b':
          buf.write('\b');
          break;
        case 'f':
          buf.write('\f');
          break;
        case 'n':
          buf.write('\n');
          break;
        case 'r':
          buf.write('\r');
          break;
        case 't':
          buf.write('\t');
          break;
        case 'u':
          if (i + 5 < s.length) {
            buf.writeCharCode(int.parse(s.substring(i + 2, i + 6), radix: 16));
            i += 5;
          }
          break;
        default:
          buf.write(s[i + 1]);
      }
      i += 2;
    } else {
      buf.write(s[i]);
      i++;
    }
  }
  return buf.toString();
}

dynamic _valueFrom(String json, _TokenData t) {
  switch (t.type) {
    case 4:
      return _unescape(json.substring(t.start + 1, t.end - 1));
    case 5:
      final raw = json.substring(t.start, t.end);
      final d = double.tryParse(raw);
      if (d == null) return raw;
      if (!raw.contains('.') && !raw.contains('e') && !raw.contains('E')) {
        return d.toInt();
      }
      return d;
    case 6:
      return json.codeUnitAt(t.start) == 0x74;
    case 7:
      return null;
    default:
      return null;
  }
}

JsonNodeType _tokenTypeToNodeType(int t) {
  switch (t) {
    case 0:
      return JsonNodeType.object;
    case 2:
      return JsonNodeType.array;
    case 4:
      return JsonNodeType.string;
    case 5:
      return JsonNodeType.number;
    case 6:
      return JsonNodeType.boolean;
    case 7:
      return JsonNodeType.null_;
    default:
      return JsonNodeType.null_;
  }
}

List<int> _directChildren(List<_TokenData> tokens, int parentIdx) {
  final out = <int>[];
  for (int i = 0; i < tokens.length; i++) {
    if (i == parentIdx) continue;
    if (tokens[i].parent == parentIdx &&
        tokens[i].type != 1 &&
        tokens[i].type != 3) {
      out.add(i);
    }
  }
  return out;
}

JsonNode _buildNode(
  String json,
  List<_TokenData> tokens,
  int idx,
  int depth, {
  String key = '',
  String parentPath = '',
}) {
  final t = tokens[idx];
  final path = parentPath.isEmpty ? '\$$key' : '$parentPath.$key';

  if (t.type != 0 && t.type != 2) {
    return JsonNode(
      key: key,
      displayKey: key,
      value: _valueFrom(json, t),
      type: _tokenTypeToNodeType(t.type),
      children: [],
      path: path,
      depth: depth,
    );
  }

  final children = <JsonNode>[];
  final isObject = t.type == 0;
  final childIndices = _directChildren(tokens, idx);

  if (isObject) {
    int? pendingKey;
    for (final ci in childIndices) {
      if (tokens[ci].type == 8) {
        pendingKey = ci;
      } else if (pendingKey != null) {
        final k = _unescape(
          json.substring(
            tokens[pendingKey].start + 1,
            tokens[pendingKey].end - 1,
          ),
        );
        children.add(
          _buildNode(json, tokens, ci, depth + 1, key: k, parentPath: path),
        );
        pendingKey = null;
      }
    }
  } else {
    int idx2 = 0;
    for (final ci in childIndices) {
      if (tokens[ci].type != 8) {
        children.add(
          _buildNode(
            json,
            tokens,
            ci,
            depth + 1,
            key: idx2.toString(),
            parentPath: path,
          ),
        );
        idx2++;
      }
    }
  }

  final dynamic containerValue;
  if (isObject) {
    final map = <String, dynamic>{};
    for (final c in children) {
      map[c.key] = c.value;
    }
    containerValue = map;
  } else {
    final list = <dynamic>[];
    for (final c in children) {
      list.add(c.value);
    }
    containerValue = list;
  }

  return JsonNode(
    key: key,
    displayKey: key,
    value: containerValue,
    type: isObject ? JsonNodeType.object : JsonNodeType.array,
    children: children,
    path: path,
    depth: depth,
  );
}

JsonNode? parseWithNative(String json) {
  final tokenize = _tokenize;
  if (tokenize == null) return null;

  final maxTokens = _estimateTokens(json);
  final jsonPtr = json.toNativeUtf8();
  final tokensPtr = calloc<_JsonToken>(maxTokens);

  try {
    final count = tokenize(jsonPtr, tokensPtr, maxTokens);
    if (count < 0) {
      debugPrint('[native] Tokenization failed with code $count');
      return null;
    }

    final rawTokens = <_JsonToken>[];
    for (int i = 0; i < count; i++) {
      rawTokens.add(tokensPtr[i]);
    }

    debugPrint(
      '[native] Parsed ${rawTokens.length} tokens from ${json.length}B JSON',
    );

    // Convert UTF-8 byte offsets to UTF-16 code unit indices
    final byteToIndex = _computeByteToIndexMap(json);
    final tokens = rawTokens.map((t) {
      final start = t.start < byteToIndex.length
          ? byteToIndex[t.start]
          : t.start;
      final end = t.end < byteToIndex.length ? byteToIndex[t.end] : t.end;
      return _TokenData(t.type, start, end, t.parent);
    }).toList();

    int rootIdx = -1;
    for (int i = 0; i < tokens.length; i++) {
      if (tokens[i].parent == -1 &&
          (tokens[i].type == 0 || tokens[i].type == 2)) {
        rootIdx = i;
        break;
      }
    }
    if (rootIdx == -1) return null;

    return _buildNode(json, tokens, rootIdx, 0);
  } catch (e) {
    debugPrint('[native] Parse error: $e');
    return null;
  } finally {
    calloc.free(tokensPtr);
    calloc.free(jsonPtr);
  }
}
