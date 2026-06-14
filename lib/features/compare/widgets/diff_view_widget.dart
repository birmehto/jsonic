import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants.dart';
import '../../../core/snackbar_helper.dart';
import '../../../data/json_diff.dart';

const _scandiGreen = Color(0xFF6AAB6A);
const _scandiRed = Color(0xFFC97070);
const _scandiOrange = Color(0xFFD4A55A);

class DiffTreeWidget extends StatelessWidget {
  const DiffTreeWidget({
    super.key,
    required this.root,
    required this.expandedPaths,
    required this.onToggle,
  });
  final DiffNode root;
  final Set<String> expandedPaths;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final children = root.isExpandable ? root.children : [root];
    final visible = flattenDiffNodes(children, expandedPaths);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final node = visible[index];
        final isExpanded = expandedPaths.contains(node.path);
        return _DiffNodeWidget(
          node: node,
          isExpanded: isExpanded,
          onToggle: onToggle,
        );
      },
    );
  }
}

class _DiffNodeWidget extends StatelessWidget {
  const _DiffNodeWidget({
    required this.node,
    required this.isExpanded,
    required this.onToggle,
  });
  final DiffNode node;
  final bool isExpanded;
  final ValueChanged<String> onToggle;

  Color get _typeColor {
    switch (node.type) {
      case DiffType.added:
        return _scandiGreen;
      case DiffType.removed:
        return _scandiRed;
      case DiffType.modified:
        return _scandiOrange;
      case DiffType.same:
        return Colors.transparent;
    }
  }

  IconData get _typeIcon {
    switch (node.type) {
      case DiffType.added:
        return Icons.add_circle_outline;
      case DiffType.removed:
        return Icons.remove_circle_outline;
      case DiffType.modified:
        return Icons.edit_outlined;
      case DiffType.same:
        return Icons.remove_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final indent = node.depth * 20.0;
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: node.type == DiffType.same
          ? Colors.transparent
          : _typeColor.withValues(alpha: 0.06),
      child: InkWell(
        onTap: node.isExpandable ? () => onToggle(node.path) : null,
        onLongPress: () => _showContextMenu(context),
        child: Padding(
          padding: EdgeInsets.only(left: indent, right: 8),
          child: SizedBox(
            height: node.type == DiffType.modified ? 48 : 32,
            child: Row(
              children: [
                if (node.isExpandable)
                  GestureDetector(
                    onTap: () => onToggle(node.path),
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 24),
                if (node.type != DiffType.same)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(_typeIcon, size: 14, color: _typeColor),
                  ),
                if (node.displayKey.isNotEmpty) ...[
                  Text(
                    node.displayKey,
                    style: const TextStyle(
                      color: AppColors.keyColor,
                      fontSize: 13,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    ':',
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 13,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (node.isExpandable)
                  Text(
                    node.type == DiffType.same
                        ? '{${node.children.length}}'
                        : '${node.children.length} ${node.label}',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                  )
                else ...[
                  _buildValue(
                    node.leftValue,
                    node.rightValue,
                    node.type,
                    context,
                  ),
                ],
                if (node.type != DiffType.same) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _typeColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      node.label,
                      style: TextStyle(
                        fontSize: 10,
                        color: _typeColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildValue(
    dynamic left,
    dynamic right,
    DiffType type,
    BuildContext context,
  ) {
    if (type == DiffType.added || type == DiffType.removed) {
      final val = type == DiffType.added ? right : left;
      final color = type == DiffType.added ? _scandiGreen : _scandiRed;
      return Flexible(
        child: Text(
          _formatValue(val),
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontFamily: 'monospace',
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    if (type == DiffType.modified) {
      return Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _formatValue(left),
              style: const TextStyle(
                color: _scandiRed,
                fontSize: 13,
                fontFamily: 'monospace',
                decoration: TextDecoration.lineThrough,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              _formatValue(right),
              style: const TextStyle(
                color: _scandiGreen,
                fontSize: 13,
                fontFamily: 'monospace',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    return Flexible(
      child: Text(
        _formatValue(left),
        style: TextStyle(
          color: Theme.of(context)
              .colorScheme
              .onSurface
              .withValues(alpha: 0.5),
          fontSize: 13,
          fontFamily: 'monospace',
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  String _formatValue(dynamic v) {
    if (v == null) return 'null';
    if (v is String) return '"$v"';
    return v.toString();
  }

  void _showContextMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                node.path,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.content_copy_outlined, size: 20),
              title: const Text('Copy Path'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: node.path));
                Navigator.pop(ctx);
                showCopySnackbar(context, 'Path copied');
              },
            ),
            if (node.leftValue != null)
              ListTile(
                leading: const Icon(Icons.copy_all_outlined, size: 20),
                title: const Text('Copy Left Value'),
                onTap: () {
                  Clipboard.setData(
                    ClipboardData(text: _formatValue(node.leftValue)),
                  );
                  Navigator.pop(ctx);
                },
              ),
            if (node.rightValue != null)
              ListTile(
                leading: const Icon(Icons.copy_all_outlined, size: 20),
                title: const Text('Copy Right Value'),
                onTap: () {
                  Clipboard.setData(
                    ClipboardData(text: _formatValue(node.rightValue)),
                  );
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }
}
