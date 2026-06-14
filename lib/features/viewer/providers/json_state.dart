import 'dart:convert';

import '../../../data/json_node.dart';
import '../../../data/json_schema.dart';
import '../../../data/theme_presets.dart';

class TabInfo {
  const TabInfo({
    required this.id,
    required this.title,
    required this.rawJson,
  });
  final String id;
  final String title;
  final String rawJson;
}

class JsonStats {
  const JsonStats({
    this.totalKeys = 0,
    this.totalArrays = 0,
    this.totalStrings = 0,
    this.totalNumbers = 0,
    this.totalBooleans = 0,
    this.totalNulls = 0,
    this.maxDepth = 0,
    this.arrayItems = 0,
    this.byteSize = 0,
  });

  final int totalKeys;
  final int totalArrays;
  final int totalStrings;
  final int totalNumbers;
  final int totalBooleans;
  final int totalNulls;
  final int maxDepth;
  final int arrayItems;
  final int byteSize;

  static JsonStats compute(String rawJson) {
    try {
      final parsed = jsonDecode(rawJson);
      int keys = 0, arrays = 0, strings = 0, numbers = 0;
      int booleans = 0, nulls = 0, arrayItems = 0;

      int depth(dynamic v, int d) {
        int max = d;
        if (v is Map) {
          for (final e in v.entries) {
            keys++;
            final nd = depth(e.value, d + 1);
            if (nd > max) max = nd;
          }
        } else if (v is List) {
          arrays++;
          arrayItems += v.length;
          for (final e in v) {
            final nd = depth(e, d + 1);
            if (nd > max) max = nd;
          }
        } else if (v is String) {
          strings++;
        } else if (v is num) {
          numbers++;
        } else if (v is bool) {
          booleans++;
        } else if (v == null) {
          nulls++;
        }
        return max;
      }

      final maxDepth = depth(parsed, 1);
      return JsonStats(
        totalKeys: keys,
        totalArrays: arrays,
        totalStrings: strings,
        totalNumbers: numbers,
        totalBooleans: booleans,
        totalNulls: nulls,
        maxDepth: maxDepth,
        arrayItems: arrayItems,
        byteSize: rawJson.length,
      );
    } catch (_) {
      return const JsonStats();
    }
  }
}

class EditAction {
  const EditAction({
    required this.description,
    required this.rawJson,
    required this.timestamp,
  });
  final String description;
  final String rawJson;
  final DateTime timestamp;
}

class JsonViewState {
  const JsonViewState({
    this.roots = const [],
    this.rawJson = '',
    this.formattedJson = '',
    this.sourceTitle,
    this.decodedJson,
    this.isLoading = false,
    this.error,
    this.expandedPaths = const {},
    this.searchQuery = '',
    this.matchedPaths = const [],
    this.currentMatchIndex = 0,
    this.editMode = false,
    this.showRaw = false,
    this.showTableView = false,
    this.showWordWrap = false,
    this.syntaxTheme = ThemePresets.scandi,
    this.fontSize = 13.0,
    this.undoStack = const [],
    this.redoStack = const [],
    this.jsonPathQuery = '',
    this.jsonPathResults = const [],
    this.validationErrors = const [],
    this.showValidation = false,
    this.tabs = const [],
    this.activeTabIndex = 0,
    this.autoRefreshInterval = 0,
    this.indentSize = 2,
  });

  final List<JsonNode> roots;
  final String rawJson;
  final String formattedJson;
  final String? sourceTitle;
  final dynamic decodedJson;
  final bool isLoading;
  final String? error;
  final Set<String> expandedPaths;
  final String searchQuery;
  final List<String> matchedPaths;
  final int currentMatchIndex;
  final bool editMode;
  final bool showRaw;
  final bool showTableView;
  final bool showWordWrap;
  final ThemePreset syntaxTheme;
  final double fontSize;
  final List<EditAction> undoStack;
  final List<EditAction> redoStack;
  final String jsonPathQuery;
  final List<String> jsonPathResults;
  final List<SchemaError> validationErrors;
  final bool showValidation;
  final List<TabInfo> tabs;
  final int activeTabIndex;
  final int autoRefreshInterval;
  final int indentSize;

  int get totalNodes {
    int count = 0;
    void walk(List<JsonNode> nodes) {
      for (final n in nodes) {
        count++;
        walk(n.children);
      }
    }
    walk(roots);
    return count;
  }

  JsonViewState copyWith({
    List<JsonNode>? roots,
    String? rawJson,
    String? formattedJson,
    String? sourceTitle,
    dynamic decodedJson,
    bool? isLoading,
    bool clearError = false,
    String? error,
    Set<String>? expandedPaths,
    String? searchQuery,
    List<String>? matchedPaths,
    int? currentMatchIndex,
    bool? editMode,
    bool? showRaw,
    bool? showTableView,
    bool? showWordWrap,
    ThemePreset? syntaxTheme,
    double? fontSize,
    List<EditAction>? undoStack,
    List<EditAction>? redoStack,
    String? jsonPathQuery,
    List<String>? jsonPathResults,
    List<SchemaError>? validationErrors,
    bool? showValidation,
    List<TabInfo>? tabs,
    int? activeTabIndex,
    int? autoRefreshInterval,
    int? indentSize,
  }) {
    return JsonViewState(
      roots: roots ?? this.roots,
      rawJson: rawJson ?? this.rawJson,
      formattedJson: formattedJson ?? this.formattedJson,
      sourceTitle: sourceTitle ?? this.sourceTitle,
      decodedJson: decodedJson ?? this.decodedJson,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      expandedPaths: expandedPaths ?? this.expandedPaths,
      searchQuery: searchQuery ?? this.searchQuery,
      matchedPaths: matchedPaths ?? this.matchedPaths,
      currentMatchIndex: currentMatchIndex ?? this.currentMatchIndex,
      editMode: editMode ?? this.editMode,
      showRaw: showRaw ?? this.showRaw,
      showTableView: showTableView ?? this.showTableView,
      showWordWrap: showWordWrap ?? this.showWordWrap,
      syntaxTheme: syntaxTheme ?? this.syntaxTheme,
      fontSize: fontSize ?? this.fontSize,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
      jsonPathQuery: jsonPathQuery ?? this.jsonPathQuery,
      jsonPathResults: jsonPathResults ?? this.jsonPathResults,
      validationErrors: validationErrors ?? this.validationErrors,
      showValidation: showValidation ?? this.showValidation,
      tabs: tabs ?? this.tabs,
      activeTabIndex: activeTabIndex ?? this.activeTabIndex,
      autoRefreshInterval: autoRefreshInterval ?? this.autoRefreshInterval,
      indentSize: indentSize ?? this.indentSize,
    );
  }
}
