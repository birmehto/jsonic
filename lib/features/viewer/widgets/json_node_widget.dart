import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants.dart';
import '../../../core/snackbar_helper.dart';
import '../../../data/json_node.dart';
import '../../../data/theme_presets.dart';

class JsonNodeWidget extends StatefulWidget {
  const JsonNodeWidget({
    super.key,
    required this.node,
    required this.isExpanded,
    required this.isSearchMatch,
    required this.isActiveSearchMatch,
    required this.searchQuery,
    required this.onToggle,
    this.editMode = false,
    this.onEdit,
    this.onDelete,
    required this.syntaxTheme,
    required this.fontSize,
  });
  final JsonNode node;
  final bool isExpanded;
  final bool isSearchMatch;
  final bool isActiveSearchMatch;
  final String searchQuery;
  final ValueChanged<String> onToggle;
  final bool editMode;
  final void Function(String path, dynamic value)? onEdit;
  final void Function(String path)? onDelete;
  final ThemePreset syntaxTheme;
  final double fontSize;

  @override
  State<JsonNodeWidget> createState() => _JsonNodeWidgetState();
}

class _JsonNodeWidgetState extends State<JsonNodeWidget> {
  bool _isEditing = false;
  late TextEditingController _editController;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController();
  }

  @override
  void didUpdateWidget(JsonNodeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEditing) {
      _editController.text = _editDisplayValue();
    }
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final indent = widget.node.depth * 20.0;

    if (_isEditing && !widget.node.isExpandable) {
      return _buildEditField(indent, cs);
    }

    return Material(
      color: widget.isActiveSearchMatch
          ? cs.tertiary.withValues(alpha: 0.15)
          : widget.isSearchMatch
              ? cs.primary.withValues(alpha: 0.08)
              : Colors.transparent,
      child: InkWell(
        onTap: widget.node.isExpandable
            ? () => widget.onToggle(widget.node.path)
            : widget.editMode
                ? _startEditing
                : null,
        onLongPress: () => _showContextMenu(context),
        hoverColor: cs.onSurface.withValues(alpha: 0.03),
        child: Padding(
          padding: EdgeInsets.only(left: indent, right: 8),
          child: SizedBox(
            height: widget.editMode ? 36 : 32,
            child: Row(
              children: [
                if (widget.node.isExpandable)
                  GestureDetector(
                    onTap: () => widget.onToggle(widget.node.path),
                    child: Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      child: AnimatedRotation(
                        turns: widget.isExpanded ? 0.25 : 0,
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
                if (widget.node.displayKey.isNotEmpty) ...[
                  Text(
                    widget.node.displayKey,
                    style: TextStyle(
                      color: Color(widget.syntaxTheme.keyColor),
                      fontSize: widget.fontSize,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    ':',
                    style: TextStyle(
                      color: Color(widget.syntaxTheme.punctuationColor),
                      fontSize: widget.fontSize,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (widget.node.isExpandable)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      widget.node.summary,
                      style: TextStyle(
                        fontSize: widget.fontSize - 2,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                    ),
                  )
                else
                  Expanded(child: _buildValue(context)),
                if (widget.editMode && !widget.node.isExpandable) ...[
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    onPressed: _startEditing,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outlined,
                      size: 14,
                      color: cs.error,
                    ),
                    onPressed: () =>
                        widget.onDelete?.call(widget.node.path),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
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

  Widget _buildEditField(double indent, ColorScheme cs) {
    return Padding(
      padding:
          EdgeInsets.only(left: indent + 24, right: 8, top: 4, bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _editController,
              autofocus: true,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontFamily: 'monospace',
                color: Color(_getValueColor(widget.node.type)),
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(color: cs.primary),
                ),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              ),
              onSubmitted: (value) {
                final parsed = _parseValue(value);
                widget.onEdit?.call(widget.node.path, parsed);
                setState(() => _isEditing = false);
              },
            ),
          ),
          IconButton(
            icon: Icon(Icons.check_outlined, size: 16, color: cs.primary),
            onPressed: () {
              final parsed = _parseValue(_editController.text);
              widget.onEdit?.call(widget.node.path, parsed);
              setState(() => _isEditing = false);
            },
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          ),
          IconButton(
            icon: const Icon(Icons.close_outlined, size: 16),
            onPressed: () => setState(() => _isEditing = false),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          ),
        ],
      ),
    );
  }

  void _startEditing() {
    _editController.text = _editDisplayValue();
    setState(() => _isEditing = true);
  }

  String _editDisplayValue() {
    if (widget.node.type == JsonNodeType.string) {
      return widget.node.value as String? ?? '';
    }
    return widget.node.formattedValue;
  }

  dynamic _parseValue(String text) {
    switch (widget.node.type) {
      case JsonNodeType.number:
        final n = num.tryParse(text);
        return n ?? text;
      case JsonNodeType.boolean:
        if (text.toLowerCase() == 'true') return true;
        if (text.toLowerCase() == 'false') return false;
        return text;
      case JsonNodeType.null_:
        if (text.toLowerCase() == 'null') return null;
        return text;
      default:
        return text;
    }
  }

  bool _isUrl(String value) {
    return value.startsWith('http://') ||
        value.startsWith('https://') ||
        value.startsWith('ftp://');
  }

  Widget _buildValue(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (widget.node.isExpandable) {
      final icon = widget.node.type == JsonNodeType.object
          ? Icons.code_outlined
          : Icons.list_outlined;
      final label =
          widget.node.type == JsonNodeType.object ? '{ }' : '[ ]';
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: cs.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: widget.fontSize,
              fontFamily: 'monospace',
              color: cs.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ),
        ],
      );
    }

    final valueStr = widget.node.formattedValue;
    final color = Color(_getValueColor(widget.node.type));
    final isUrl = widget.node.type == JsonNodeType.string && _isUrl(valueStr);

    if (isUrl) {
      return GestureDetector(
        onTap: () async {
          final uri = Uri.tryParse(valueStr);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Text(
          valueStr,
          style: TextStyle(
            color: cs.primary,
            fontSize: widget.fontSize,
            fontFamily: 'monospace',
            decoration: TextDecoration.underline,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    return Text(
      valueStr,
      style: TextStyle(
        color: color,
        fontSize: widget.fontSize,
        fontFamily: 'monospace',
      ),
      overflow: TextOverflow.ellipsis,
    );
  }

  int _getValueColor(JsonNodeType type) {
    switch (type) {
      case JsonNodeType.string:
        return widget.syntaxTheme.stringColor;
      case JsonNodeType.number:
        return widget.syntaxTheme.numberColor;
      case JsonNodeType.boolean:
        return widget.syntaxTheme.booleanColor;
      case JsonNodeType.null_:
        return widget.syntaxTheme.nullColor;
      default:
        return widget.syntaxTheme.punctuationColor;
    }
  }

  void _showContextMenu(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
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
                widget.node.path,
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
              title: const Text(AppStrings.copyPath),
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: widget.node.path));
                Navigator.pop(ctx);
                showCopySnackbar(context, 'Path copied');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_all_outlined, size: 20),
              title: const Text(AppStrings.copyValue),
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: widget.node.formattedValue));
                Navigator.pop(ctx);
                showCopySnackbar(context, 'Value copied');
              },
            ),
            if (widget.node.isExpandable)
              ListTile(
                leading: const Icon(Icons.copy_all_outlined, size: 20),
                title: const Text('Copy subtree as JSON'),
                onTap: () {
                  Clipboard.setData(
                      ClipboardData(text: widget.node.value.toString()));
                  Navigator.pop(ctx);
                  showCopySnackbar(context, 'Subtree JSON copied');
                },
              ),
            if (widget.editMode && !widget.node.isExpandable) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.edit_outlined, size: 20),
                title: const Text(AppStrings.edit),
                onTap: () {
                  Navigator.pop(ctx);
                  _startEditing();
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outlined,
                  size: 20,
                  color: cs.error,
                ),
                title: Text(
                  AppStrings.delete,
                  style: TextStyle(color: cs.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onDelete?.call(widget.node.path);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.playlist_add_outlined, size: 20),
                title: const Text('Add child'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddDialog(context);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final keyController = TextEditingController();
    String valueType = 'string';
    final valueController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add child'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyController,
              decoration: const InputDecoration(
                labelText: 'Key',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: valueType,
              items: [
                'string',
                'number',
                'boolean',
                'null',
                'object',
                'array',
              ]
                  .map((t) =>
                      DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) =>
                  setState(() => valueType = v ?? 'string'),
              decoration: const InputDecoration(
                labelText: 'Type',
                isDense: true,
              ),
            ),
            if (valueType != 'object' &&
                valueType != 'array' &&
                valueType != 'null') ...[
              const SizedBox(height: 8),
              TextField(
                controller: valueController,
                decoration: InputDecoration(
                  labelText: 'Value',
                  hintText: valueType == 'boolean'
                      ? 'true/false'
                      : 'Enter value',
                  isDense: true,
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final key = keyController.text.trim();
              if (key.isEmpty) return;
              dynamic value;
              switch (valueType) {
                case 'string':
                  value = valueController.text;
                  break;
                case 'number':
                  value =
                      num.tryParse(valueController.text) ?? 0;
                  break;
                case 'boolean':
                  value =
                      valueController.text.toLowerCase() == 'true';
                  break;
                case 'null':
                  value = null;
                  break;
                case 'object':
                  value = <String, dynamic>{};
                  break;
                case 'array':
                  value = <dynamic>[];
                  break;
              }
              widget.onEdit?.call(widget.node.path, {
                ...(widget.node.value as Map),
                key: value,
              });
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
