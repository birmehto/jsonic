import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:uuid/uuid.dart';

import '../../../data/json_node.dart';
import '../../../data/json_path.dart';
import '../../../data/json_schema.dart';
import '../../../data/theme_presets.dart';
import '../../../native/json_bridge.dart' as native;
import '../../../providers/json_settings_provider.dart';
import 'json_state.dart';

dynamic _decodeJson(String text) => jsonDecode(text);

String _reformatJson((String json, String indent) args) {
  final (json, indent) = args;
  return JsonEncoder.withIndent(indent).convert(jsonDecode(json));
}

class JsonViewNotifier extends StateNotifier<JsonViewState> {
  JsonViewNotifier({JsonSettings? settings})
    : _dio =
          (Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
                headers: {'Accept': 'application/json'},
              ),
            )
            ..interceptors.add(LogInterceptor())),
      super(JsonViewState(
        fontSize: (settings ?? const JsonSettings()).fontSize,
        indentSize: (settings ?? const JsonSettings()).indentSize,
        syntaxTheme: (settings ?? const JsonSettings()).theme,
        showWordWrap: (settings ?? const JsonSettings()).wordWrap,
      ));
  Timer? _autoRefreshTimer;
  final Dio _dio;

  void setLoading({required bool loading}) {
    state = state.copyWith(isLoading: loading);
  }

  void setError(String? error) {
    state = state.copyWith(error: error, isLoading: false);
  }

  void _pushUndo(String description) {
    final action = EditAction(
      description: description,
      rawJson: state.rawJson,
      timestamp: DateTime.now(),
    );
    final stack = [action, ...state.undoStack].take(50).toList();
    state = state.copyWith(undoStack: stack, redoStack: []);
  }

  Future<void> undo() async {
    if (state.undoStack.isEmpty) return;
    final redoAction = EditAction(
      description: 'Undo ${state.undoStack.first.description}',
      rawJson: state.rawJson,
      timestamp: DateTime.now(),
    );
    final prev = state.undoStack.first.rawJson;
    await loadFromText(prev, title: state.sourceTitle);
    state = state.copyWith(
      undoStack: state.undoStack.skip(1).toList(),
      redoStack: [redoAction, ...state.redoStack].take(50).toList(),
    );
  }

  Future<void> redo() async {
    if (state.redoStack.isEmpty) return;
    final undoAction = EditAction(
      description: 'Redo ${state.redoStack.first.description}',
      rawJson: state.rawJson,
      timestamp: DateTime.now(),
    );
    final next = state.redoStack.first.rawJson;
    await loadFromText(next, title: state.sourceTitle);
    state = state.copyWith(
      redoStack: state.redoStack.skip(1).toList(),
      undoStack: [undoAction, ...state.undoStack].take(50).toList(),
    );
  }

  Future<void> loadFromText(String text, {String? title}) async {
    setLoading(loading: true);
    await Future<void>.delayed(Duration.zero);
    try {
      final List<JsonNode> roots;
      String formattedJson;
      dynamic decoded;
      // Use native C parser when available (fast path for large JSON)
      final nativeRoot = await compute(native.parseWithNative, text);
      if (nativeRoot != null) {
        debugPrint('[provider] Using native C parser');
        roots = nativeRoot.isExpandable ? nativeRoot.children : [nativeRoot];
        final indent = ' ' * state.indentSize;
        formattedJson = await compute(_reformatJson, (text, indent));
        decoded = await compute(_decodeJson, text);
      } else {
        debugPrint('[provider] Falling back to Dart parser');
        decoded = await compute(_decodeJson, text);
        final root = parseJson('', '', decoded, '', 0);
        roots = root.isExpandable ? root.children : [root];
        final indent = ' ' * state.indentSize;
        formattedJson = JsonEncoder.withIndent(indent).convert(decoded);
      }

      final expandedPaths = <String>{};
      expandedPaths.add(roots.first.path);

      final matchResult = _computeMatches(roots, state.searchQuery);
      state = state.copyWith(
        roots: roots,
        rawJson: text,
        formattedJson: formattedJson,
        decodedJson: decoded,
        sourceTitle: title ?? 'Untitled',
        isLoading: false,
        expandedPaths: expandedPaths,
        matchedPaths: matchResult,
        clearError: true,
      );
    } catch (e) {
      setError(
        'Invalid JSON: ${e.toString().replaceFirst('FormatException: ', '')}',
      );
    }
  }

  Future<void> loadFromFile() async {
    try {
      final result = await FilePicker.pickFiles();
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);

      await loadFromText(content, title: file.name);
    } catch (e) {
      setError('Failed to read file: $e');
    }
  }

  Future<void> loadFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) {
      setError('Clipboard is empty');
      return;
    }
    await loadFromText(text, title: 'Clipboard');
  }

  Future<void> loadFromUrl(
    String url, {
    String method = 'GET',
    Map<String, String>? headers,
    String? body,
  }) async {
    if (url.isEmpty) return;

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      setError('No internet connection');
      return;
    }

    setLoading(loading: true);
    try {
      final opts = Options(method: method.toUpperCase(), headers: headers);
      final response = await _dio.request(url, options: opts, data: body);

      if (response.statusCode! >= 200 && response.statusCode! < 300) {
        final ct = (response.headers.value('content-type') ?? '').toLowerCase();
        if (!ct.contains('json') && !ct.contains('text')) {
          setError('Response is $ct, expected JSON');
          return;
        }
        await loadFromText(jsonEncode(response.data), title: url);
      } else {
        setError('HTTP ${response.statusCode}: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      final msg = switch (e.type) {
        DioExceptionType.connectionTimeout => 'Connection timed out',
        DioExceptionType.receiveTimeout => 'Response timed out',
        DioExceptionType.badResponse =>
          'HTTP ${e.response?.statusCode}: ${e.response?.statusMessage}',
        DioExceptionType.connectionError => 'Could not connect to server',
        _ => 'Network error: ${e.message}',
      };
      setError(msg);
    } catch (e) {
      setError('Network error: $e');
    }
  }

  void toggleExpand(String path) {
    final expanded = Set<String>.from(state.expandedPaths);
    if (expanded.contains(path)) {
      expanded.remove(path);
    } else {
      expanded.add(path);
    }
    state = state.copyWith(expandedPaths: expanded);
  }

  void expandAll() {
    final allPaths = <String>{};
    void walk(List<JsonNode> nodes) {
      for (final n in nodes) {
        if (n.isExpandable) {
          allPaths.add(n.path);
          walk(n.children);
        }
      }
    }
    walk(state.roots);
    state = state.copyWith(expandedPaths: allPaths);
  }

  void collapseAll() {
    state = state.copyWith(expandedPaths: {});
  }

  void setSearch(String query) {
    final matches = _computeMatches(state.roots, query);
    state = state.copyWith(
      searchQuery: query,
      matchedPaths: matches,
      currentMatchIndex: matches.isEmpty ? 0 : 0,
    );

    if (query.isNotEmpty && matches.isNotEmpty) {
      final expanded = Set<String>.from(state.expandedPaths);
      for (final match in matches) {
        final parts = match.split('.');
        for (var i = 1; i < parts.length; i++) {
          expanded.add(parts.take(i + 1).join('.'));
        }
      }
      state = state.copyWith(expandedPaths: expanded);
    }
  }

  void nextMatch() {
    if (state.matchedPaths.isEmpty) return;
    final next = (state.currentMatchIndex + 1) % state.matchedPaths.length;
    state = state.copyWith(currentMatchIndex: next);
  }

  void previousMatch() {
    if (state.matchedPaths.isEmpty) return;
    final prev =
        (state.currentMatchIndex - 1 + state.matchedPaths.length) %
        state.matchedPaths.length;
    state = state.copyWith(currentMatchIndex: prev);
  }

  void toggleRawView() {
    state = state.copyWith(showRaw: !state.showRaw);
  }

  void toggleWordWrap() {
    state = state.copyWith(showWordWrap: !state.showWordWrap);
  }

  void toggleEditMode() {
    state = state.copyWith(editMode: !state.editMode);
  }

  void toggleTableView() {
    state = state.copyWith(showTableView: !state.showTableView);
  }

  Future<void> editNodeValue(String path, dynamic newValue) async {
    try {
      final old = jsonDecode(state.rawJson);
      _pushUndo('Edit $path');
      _setValueAtPath(old, path, newValue);
      await loadFromText(jsonEncode(old), title: state.sourceTitle);
    } catch (_) {}
  }

  Future<void> deleteNode(String path) async {
    try {
      final old = jsonDecode(state.rawJson);
      _pushUndo('Delete $path');
      _removeAtPath(old, path);
      await loadFromText(jsonEncode(old), title: state.sourceTitle);
    } catch (_) {}
  }

  Future<void> addNode(String parentPath, String key, dynamic value) async {
    try {
      final old = jsonDecode(state.rawJson);
      _pushUndo('Add $parentPath.$key');
      _addAtPath(old, parentPath, key, value);
      await loadFromText(jsonEncode(old), title: state.sourceTitle);
    } catch (_) {}
  }

  void _setValueAtPath(dynamic node, String path, dynamic value) {
    final parts =
        path.replaceFirst('\$', '').split(RegExp(r'\.(?![^\[]*\])'));
    var current = node;
    for (var i = 1; i < parts.length - 1; i++) {
      final part =
          parts[i].replaceAll(RegExp(r'\[(\d+)\]'), r'[$1]');
      if (part.contains('[') && part.contains(']')) {
        final idx = int.parse(
          part.substring(part.indexOf('[') + 1, part.indexOf(']')),
        );
        current = current[idx];
      } else {
        current = current[part];
      }
    }
    final last = parts.last;
    if (last.contains('[') && last.contains(']')) {
      final idx = int.parse(
        last.substring(last.indexOf('[') + 1, last.indexOf(']')),
      );
      current[idx] = value;
    } else {
      current[last] = value;
    }
  }

  void _removeAtPath(dynamic node, String path) {
    _setValueAtPath(node, path, '__DELETE__');
    final parts =
        path.replaceFirst('\$', '').split(RegExp(r'\.(?![^\[]*\])'));
    var current = node;
    for (var i = 1; i < parts.length - 1; i++) {
      final part = parts[i];
      if (part.contains('[')) {
        final idx = int.parse(
          part.substring(part.indexOf('[') + 1, part.indexOf(']')),
        );
        current = current[idx];
      } else {
        current = current[part];
      }
    }
    final last = parts.last;
    if (last.contains('[')) {
      final idx = int.parse(
        last.substring(last.indexOf('[') + 1, last.indexOf(']')),
      );
      if (current is List) current.removeAt(idx);
    } else if (current is Map) {
      current.remove(last);
    }
  }

  void _addAtPath(
      dynamic node, String path, String key, dynamic value) {
    final parts =
        path.replaceFirst('\$', '').split(RegExp(r'\.(?![^\[]*\])'));
    var current = node;
    for (final part in parts) {
      if (part.isEmpty) continue;
      if (part.contains('[')) {
        final idx = int.parse(
          part.substring(part.indexOf('[') + 1, part.indexOf(']')),
        );
        current = current[idx];
      } else {
        current = current[part];
      }
    }
    if (current is Map) {
      current[key] = value;
    } else if (current is List) {
      final idx = int.tryParse(key);
      if (idx != null) {
        current.insert(idx, value);
      } else {
        current.add(value);
      }
    }
  }

  void setJsonPathQuery(String query) {
    if (query.isEmpty || !query.startsWith('\$')) {
      state = state.copyWith(jsonPathQuery: query, jsonPathResults: []);
      return;
    }
    try {
      final parsed = jsonDecode(state.rawJson);
      final result = JsonPathQuery.evaluate(query, parsed);
      state = state.copyWith(
        jsonPathQuery: query,
        jsonPathResults: result.paths,
      );

      if (result.paths.isNotEmpty) {
        final expanded = Set<String>.from(state.expandedPaths);
        for (final match in result.paths) {
          final parts = match.split('.');
          for (var i = 1; i < parts.length; i++) {
            expanded.add(parts.take(i + 1).join('.'));
          }
        }
        state = state.copyWith(expandedPaths: expanded);
      }
    } catch (_) {
      state = state.copyWith(jsonPathQuery: query, jsonPathResults: []);
    }
  }

  void validateWithSchema(String schemaText) {
    try {
      final schema = jsonDecode(schemaText);
      final data = jsonDecode(state.rawJson);
      final errors = JsonSchemaValidator.validate(schema, data);
      state = state.copyWith(validationErrors: errors, showValidation: true);
    } catch (e) {
      state = state.copyWith(
        validationErrors: [
          SchemaError(path: '\$', message: 'Invalid schema: $e'),
        ],
        showValidation: true,
      );
    }
  }

  void toggleValidation() {
    state = state.copyWith(showValidation: !state.showValidation);
  }

  String get formattedJson => state.formattedJson.isNotEmpty
      ? state.formattedJson
      : state.rawJson;

  String get minifiedJson {
    try {
      final parsed = jsonDecode(state.rawJson);
      return jsonEncode(parsed);
    } catch (_) {
      return state.rawJson;
    }
  }

  void applySettings(JsonSettings s) {
    state = state.copyWith(
      fontSize: s.fontSize,
      indentSize: s.indentSize,
      syntaxTheme: s.theme,
      showWordWrap: s.wordWrap,
    );
  }

  void setFontSize(double size) {
    state = state.copyWith(fontSize: size.clamp(8.0, 32.0));
  }

  void setIndentSize(int size) {
    final indent = ' ' * size.clamp(2, 8);
    state = state.copyWith(
      indentSize: size.clamp(2, 8),
      formattedJson: _reformat(indent),
    );
  }

  String _reformat(String indent) {
    try {
      final parsed = jsonDecode(state.rawJson);
      return JsonEncoder.withIndent(indent).convert(parsed);
    } catch (_) {
      return state.rawJson;
    }
  }

  void setSyntaxTheme(ThemePreset theme) {
    state = state.copyWith(syntaxTheme: theme);
  }

  Future<void> openTab(String json, String title) async {
    final tabs = List<TabInfo>.from(state.tabs);
    tabs.add(TabInfo(id: const Uuid().v4(), title: title, rawJson: json));
    final index = tabs.length - 1;
    state = state.copyWith(tabs: tabs, activeTabIndex: index);
    await loadFromText(json, title: title);
  }

  Future<void> switchTab(int index) async {
    if (index < 0 || index >= state.tabs.length) return;
    final tab = state.tabs[index];
    state = state.copyWith(activeTabIndex: index);
    await loadFromText(tab.rawJson, title: tab.title);
  }

  Future<void> closeTab(int index) async {
    if (state.tabs.isEmpty) return;
    final tabs = List<TabInfo>.from(state.tabs);
    tabs.removeAt(index);
    final newIndex = index >= tabs.length ? tabs.length - 1 : index;
    state = state.copyWith(tabs: tabs, activeTabIndex: newIndex);
    if (tabs.isNotEmpty) {
      await loadFromText(tabs[newIndex].rawJson, title: tabs[newIndex].title);
    }
  }

  void startAutoRefresh(
    int intervalSeconds,
    String url, {
    String method = 'GET',
    Map<String, String>? headers,
    String? body,
  }) {
    stopAutoRefresh();
    _autoRefreshTimer =
        Timer.periodic(Duration(seconds: intervalSeconds), (_) {
      loadFromUrl(url, method: method, headers: headers, body: body);
    });
    state = state.copyWith(autoRefreshInterval: intervalSeconds);
  }

  void stopAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    state = state.copyWith();
  }

  void clear() {
    stopAutoRefresh();
    state = const JsonViewState();
  }

  List<String> _computeMatches(List<JsonNode> nodes, String query) {
    if (query.isEmpty) return [];
    final matches = <String>[];
    void walk(List<JsonNode> list) {
      for (final n in list) {
        if (n.matchesSearch(query)) {
          matches.add(n.path);
        }
        walk(n.children);
      }
    }
    walk(nodes);
    return matches;
  }
}

final jsonViewProvider =
    StateNotifierProvider<JsonViewNotifier, JsonViewState>(
  (ref) {
    final settings = ref.read(jsonSettingsProvider);
    return JsonViewNotifier(settings: settings);
  },
);
