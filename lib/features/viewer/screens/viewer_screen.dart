import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants.dart';
import '../../../core/snackbar_helper.dart';
import '../../../data/json_schema.dart';
import '../../../providers/history_provider.dart';
import '../../../providers/json_settings_provider.dart';
import '../providers/json_provider.dart';
import '../providers/json_state.dart';
import '../widgets/json_tree_widget.dart';
import '../widgets/raw_json_widget.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/table_view.dart';
import '../widgets/utility_panel.dart';

class ViewerScreen extends ConsumerStatefulWidget {
  const ViewerScreen({super.key});

  @override
  ConsumerState<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends ConsumerState<ViewerScreen> {
  bool _showSearch = false;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final ctrl =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;

    if (ctrl && event.logicalKey == LogicalKeyboardKey.keyF) {
      setState(() => _showSearch = !_showSearch);
      return;
    }
    if (ctrl && event.logicalKey == LogicalKeyboardKey.keyE) {
      ref.read(jsonViewProvider.notifier).expandAll();
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() => _showSearch = false);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(jsonViewProvider.select((s) => s.error), (_, next) {
      if (next != null) showErrorSnackbar(context, next);
    });

    ref.listen<JsonSettings>(jsonSettingsProvider, (_, next) {
      ref.read(jsonViewProvider.notifier).applySettings(next);
    });

    final state = ref.watch(jsonViewProvider);
    final notifier = ref.read(jsonViewProvider.notifier);
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.of(context).size.width >= 900;

    if (state.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.loading)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.errorOccurred)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 48, color: cs.error),
                const SizedBox(height: 12),
                SelectableText(state.error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        appBar: AppBar(
          title: Text(state.sourceTitle ?? AppStrings.appName),
          actions: [
            if (!state.showRaw && !state.showTableView)
              IconButton(
                icon: Icon(
                  state.editMode
                      ? Icons.edit_off_outlined
                      : Icons.edit_outlined,
                ),
                tooltip: AppStrings.editMode,
                onPressed: notifier.toggleEditMode,
              ),
            if (!state.showRaw) ...[
              IconButton(
                icon: const Icon(Icons.search_outlined),
                tooltip: 'Search (Ctrl+F)',
                onPressed: () => setState(() => _showSearch = !_showSearch),
              ),
              IconButton(
                icon: Icon(
                  state.showTableView
                      ? Icons.account_tree_outlined
                      : Icons.table_chart_outlined,
                ),
                tooltip: state.showTableView
                    ? AppStrings.tree
                    : AppStrings.table,
                onPressed: notifier.toggleTableView,
              ),
            ],
            IconButton(
              icon: Icon(
                state.showRaw
                    ? Icons.account_tree_outlined
                    : Icons.code_outlined,
              ),
              tooltip: state.showRaw ? AppStrings.format : AppStrings.rawJson,
              onPressed: notifier.toggleRawView,
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_outlined),
              onSelected: (value) => _onMenuAction(value, notifier, context),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'expand',
                  child: Text(AppStrings.expandAll),
                ),
                const PopupMenuItem(
                  value: 'collapse',
                  child: Text(AppStrings.collapseAll),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'copy',
                  child: Text(AppStrings.copyJson),
                ),
                const PopupMenuItem(
                  value: 'copy_min',
                  child: Text('Copy Minified'),
                ),
                const PopupMenuItem(
                  value: 'share',
                  child: Text(AppStrings.share),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'bookmark',
                  child: Text('Save to History'),
                ),
                const PopupMenuItem(value: 'stats', child: Text('Statistics')),
                if (state.showRaw)
                  PopupMenuItem(
                    value: 'wordwrap',
                    child: Row(
                      children: [
                        const Text('Word Wrap'),
                        const Spacer(),
                        Icon(state.showWordWrap ? Icons.check : null, size: 18),
                      ],
                    ),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'shortcuts',
                  child: Text('Keyboard Shortcuts'),
                ),
                const PopupMenuItem(
                  value: 'tools',
                  child: Text(AppStrings.tools),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            if (state.tabs.length > 1) _buildTabBar(state, notifier),
            if (_showSearch && !state.showRaw && !state.showTableView)
              JsonSearchBar(
                controller: _searchController,
                matchCount: state.matchedPaths.length,
                currentIndex: state.currentMatchIndex,
                onChanged: (query) => notifier.setSearch(query),
                onNext: notifier.nextMatch,
                onPrevious: notifier.previousMatch,
                onClose: () {
                  setState(() => _showSearch = false);
                  _searchController.clear();
                  notifier.setSearch('');
                },
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: state.showRaw
                    ? JsonRawWidget(
                        key: const ValueKey('raw'),
                        json: notifier.formattedJson,
                        fontSize: state.fontSize,
                        theme: state.syntaxTheme,
                        controller: _scrollController,
                        wordWrap: state.showWordWrap,
                      )
                    : state.showTableView
                    ? TableView(
                        key: const ValueKey('table'),
                        data: state.decodedJson,
                        fontSize: state.fontSize,
                      )
                    : state.roots.isEmpty
                    ? const Center(
                        key: ValueKey('empty'),
                        child: Text('No data'),
                      )
                    : JsonTreeWidget(
                        key: const ValueKey('tree'),
                        nodes: state.roots,
                        expandedPaths: state.expandedPaths,
                        searchQuery: state.searchQuery,
                        matchedPaths: state.matchedPaths,
                        currentMatchIndex: state.currentMatchIndex,
                        onToggle: notifier.toggleExpand,
                        editMode: state.editMode,
                        onEdit: (path, value) =>
                            notifier.editNodeValue(path, value),
                        onDelete: (path) => notifier.deleteNode(path),
                        syntaxTheme: state.syntaxTheme,
                        fontSize: state.fontSize,
                      ),
              ),
            ),
            _StatusBar(
              totalNodes: state.totalNodes,
              byteSize: state.rawJson.length,
              editMode: state.editMode,
              matchedPaths: state.matchedPaths,
              currentMatchIndex: state.currentMatchIndex,
              validationErrors: state.validationErrors,
              isWide: isWide,
            ),
          ],
        ),
      ),
    );
  }

  void _onMenuAction(
    String value,
    JsonViewNotifier notifier,
    BuildContext context,
  ) {
    switch (value) {
      case 'expand':
        notifier.expandAll();
        break;
      case 'collapse':
        notifier.collapseAll();
        break;
      case 'copy':
        Clipboard.setData(ClipboardData(text: notifier.formattedJson));
        showCopySnackbar(context, 'Copied');
        break;
      case 'copy_min':
        Clipboard.setData(ClipboardData(text: notifier.minifiedJson));
        showCopySnackbar(context, 'Minified JSON copied');
        break;
      case 'share':
        SharePlus.instance.share(ShareParams(text: notifier.formattedJson));
        break;
      case 'bookmark':
        _saveToHistory(context);
        break;
      case 'stats':
        _showStats(context);
        break;
      case 'wordwrap':
        notifier.toggleWordWrap();
        break;
      case 'shortcuts':
        _showShortcuts(context);
        break;
      case 'tools':
        _showTools(context);
        break;
    }
  }

  void _showStats(BuildContext context) {
    final state = ref.read(jsonViewProvider);
    final stats = JsonStats.compute(state.rawJson);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('JSON Statistics'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statRow('Total Keys', '${stats.totalKeys}'),
            _statRow('Arrays', '${stats.totalArrays}'),
            _statRow('Array Items', '${stats.arrayItems}'),
            _statRow('Strings', '${stats.totalStrings}'),
            _statRow('Numbers', '${stats.totalNumbers}'),
            _statRow('Booleans', '${stats.totalBooleans}'),
            _statRow('Nulls', '${stats.totalNulls}'),
            _statRow('Max Depth', '${stats.maxDepth}'),
            _statRow('Size', _bytesStr(stats.byteSize)),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _bytesStr(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _saveToHistory(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        final state = ref.read(jsonViewProvider);
        return AlertDialog(
          title: const Text('Save to History'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Enter a name...',
              labelText: 'Title',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = controller.text.trim();
                if (title.isNotEmpty) {
                  ref
                      .read(historyProvider.notifier)
                      .add(state.rawJson, title: title);
                }
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabBar(JsonViewState state, JsonViewNotifier notifier) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant, width: 0.5),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: state.tabs.length + 1,
        itemBuilder: (context, index) {
          if (index == state.tabs.length) {
            return IconButton(
              icon: Icon(
                Icons.add_outlined,
                size: 18,
                color: cs.onSurfaceVariant,
              ),
              tooltip: 'New tab',
              onPressed: () {},
              padding: const EdgeInsets.symmetric(horizontal: 8),
              constraints: const BoxConstraints(),
            );
          }
          final tab = state.tabs[index];
          final isActive = index == state.activeTabIndex;
          return GestureDetector(
            onTap: () => notifier.switchTab(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isActive ? cs.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tab.title,
                    style: TextStyle(
                      fontSize: 13,
                      color: isActive ? cs.onSurface : cs.onSurfaceVariant,
                      fontWeight: isActive
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => notifier.closeTab(index),
                    child: Icon(
                      Icons.close_outlined,
                      size: 14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showShortcuts(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keyboard Shortcuts'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _shortcutRow('Ctrl+F', 'Toggle search'),
            _shortcutRow('Ctrl+E', 'Expand all nodes'),
            _shortcutRow('Escape', 'Close search'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _shortcutRow(String key, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              key,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(desc, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  void _showTools(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) {
        final notifier = ref.read(jsonViewProvider.notifier);
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (ctx, scrollController) => SingleChildScrollView(
            controller: scrollController,
            child: Consumer(
              builder: (context, ref2, _) {
                final s = ref2.watch(jsonViewProvider);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                      child: Row(
                        children: [
                          const Text(
                            AppStrings.tools,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close_outlined),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    UtilityPanel(
                      rawJson: s.rawJson,
                      currentTheme: s.syntaxTheme,
                      fontSize: s.fontSize,
                      indentSize: s.indentSize,
                      onFontSizeChanged: notifier.setFontSize,
                      onThemeChanged: notifier.setSyntaxTheme,
                      onIndentSizeChanged: notifier.setIndentSize,
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.totalNodes,
    required this.byteSize,
    required this.editMode,
    required this.matchedPaths,
    required this.currentMatchIndex,
    required this.validationErrors,
    required this.isWide,
  });
  final int totalNodes;
  final int byteSize;
  final bool editMode;
  final List<String> matchedPaths;
  final int currentMatchIndex;
  final List<SchemaError> validationErrors;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    String bytesStr(int bytes) {
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: isWide ? 8 : 6),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant, width: 0.5)),
      ),
      child: Row(
        children: [
          Text(
            isWide
                ? '$totalNodes nodes  ·  ${bytesStr(byteSize)}'
                : '$totalNodes nodes',
            style: TextStyle(
              fontSize: isWide ? 12 : 11,
              color: cs.onSurfaceVariant,
            ),
          ),
          if (!isWide) ...[
            const SizedBox(width: 12),
            Text(
              bytesStr(byteSize),
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ],
          if (editMode)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                'Editing',
                style: TextStyle(fontSize: 11, color: cs.primary),
              ),
            ),
          if (matchedPaths.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '${currentMatchIndex + 1}/${matchedPaths.length}',
                style: const TextStyle(fontSize: 11, color: AppColors.warning),
              ),
            ),
          if (isWide && validationErrors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                '${validationErrors.length} schema errors',
                style: TextStyle(fontSize: 11, color: cs.error),
              ),
            ),
          const Spacer(),
          if (!isWide && validationErrors.isNotEmpty)
            Text(
              '${validationErrors.length} errors',
              style: TextStyle(fontSize: 11, color: cs.error),
            ),
        ],
      ),
    );
  }
}
