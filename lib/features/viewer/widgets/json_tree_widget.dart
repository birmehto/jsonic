import 'package:flutter/material.dart';

import '../../../data/json_node.dart';
import '../../../data/theme_presets.dart';
import 'json_node_widget.dart';

class JsonTreeWidget extends StatelessWidget {
  const JsonTreeWidget({
    super.key,
    required this.nodes,
    required this.expandedPaths,
    required this.searchQuery,
    required this.matchedPaths,
    required this.currentMatchIndex,
    required this.onToggle,
    this.editMode = false,
    this.onEdit,
    this.onDelete,
    required this.syntaxTheme,
    required this.fontSize,
  });
  final List<JsonNode> nodes;
  final Set<String> expandedPaths;
  final String searchQuery;
  final List<String> matchedPaths;
  final int currentMatchIndex;
  final ValueChanged<String> onToggle;
  final bool editMode;
  final void Function(String path, dynamic value)? onEdit;
  final void Function(String path)? onDelete;
  final ThemePreset syntaxTheme;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final visible = _flatten(nodes, expandedPaths);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final node = visible[index];
        final isExpanded = expandedPaths.contains(node.path);
        final matchIndex = matchedPaths.indexOf(node.path);
        return JsonNodeWidget(
          node: node,
          isExpanded: isExpanded,
          isSearchMatch: matchIndex >= 0,
          isActiveSearchMatch: matchIndex == currentMatchIndex,
          searchQuery: searchQuery,
          onToggle: onToggle,
          editMode: editMode,
          onEdit: onEdit,
          onDelete: onDelete,
          syntaxTheme: syntaxTheme,
          fontSize: fontSize,
        );
      },
    );
  }

  List<JsonNode> _flatten(List<JsonNode> nodes, Set<String> expanded) {
    final result = <JsonNode>[];
    void walk(List<JsonNode> list) {
      for (final n in list) {
        result.add(n);
        if (n.isExpandable && expanded.contains(n.path)) {
          walk(n.children);
        }
      }
    }

    walk(nodes);
    return result;
  }
}
