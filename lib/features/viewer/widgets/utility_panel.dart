import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants.dart';
import '../../../core/snackbar_helper.dart';
import '../../../data/json_export.dart';
import '../../../data/theme_presets.dart';
import '../providers/json_state.dart';

class UtilityPanel extends StatelessWidget {
  const UtilityPanel({
    super.key,
    required this.rawJson,
    required this.currentTheme,
    required this.fontSize,
    required this.indentSize,
    required this.onFontSizeChanged,
    required this.onThemeChanged,
    required this.onIndentSizeChanged,
  });
  final String rawJson;
  final ThemePreset currentTheme;
  final double fontSize;
  final int indentSize;
  final ValueChanged<double> onFontSizeChanged;
  final ValueChanged<ThemePreset> onThemeChanged;
  final ValueChanged<int> onIndentSizeChanged;

  @override
  Widget build(BuildContext context) {
    final stats = JsonStats.compute(rawJson);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('Export', Icons.file_download_outlined, [
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('Copy Minified'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _minifiedJson));
                    _showSnack(context, 'Minified JSON copied');
                  },
                ),
                ActionChip(
                  label: const Text('Copy CSV'),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: JsonExport.toCsv(jsonDecode(rawJson)),
                      ),
                    );
                    _showSnack(context, 'CSV copied');
                  },
                ),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          _section('Font Size', Icons.text_fields_outlined, [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_outlined, size: 18),
                  onPressed: () => onFontSizeChanged(fontSize - 1),
                ),
                SizedBox(
                  width: 60,
                  child: Center(
                    child: Text(
                      '${fontSize.toInt()}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_outlined, size: 18),
                  onPressed: () => onFontSizeChanged(fontSize + 1),
                ),
                const Spacer(),
                SizedBox(
                  width: 120,
                  child: Slider(
                    value: fontSize,
                    min: 8,
                    max: 32,
                    onChanged: onFontSizeChanged,
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          _section('Indent Size', Icons.space_bar_outlined, [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 2, label: Text('2')),
                ButtonSegment(value: 4, label: Text('4')),
                ButtonSegment(value: 8, label: Text('8')),
              ],
              selected: {indentSize},
              onSelectionChanged: (v) => onIndentSizeChanged(v.first),
            ),
          ]),
          const SizedBox(height: 16),
          _section('Syntax Theme', Icons.palette_outlined, [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: ThemePresets.all.map((theme) {
                final selected = theme.name == currentTheme.name;
                return ChoiceChip(
                  label: Text(theme.name, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: (_) => onThemeChanged(theme),
                );
              }).toList(),
            ),
          ]),
          const SizedBox(height: 16),
          _section('Statistics', Icons.bar_chart_outlined, [
            _statRow('Keys', '${stats.totalKeys}', context),
            _statRow('Arrays', '${stats.totalArrays}', context),
            _statRow('Array Items', '${stats.arrayItems}', context),
            _statRow('Strings', '${stats.totalStrings}', context),
            _statRow('Numbers', '${stats.totalNumbers}', context),
            _statRow('Booleans', '${stats.totalBooleans}', context),
            _statRow('Nulls', '${stats.totalNulls}', context),
            _statRow('Max Depth', '${stats.maxDepth}', context),
            _statRow('Size', _bytesStr(stats.byteSize), context),
          ]),
          const SizedBox(height: 16),
          _section('Utils', Icons.build_outlined, [
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('Validate JSON'),
                  onPressed: () => _validateJson(context),
                ),
                ActionChip(
                  label: const Text('Base64 Decode'),
                  onPressed: () => _base64Decode(context),
                ),
              ],
            ),
          ]),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 12)),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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

  String get _minifiedJson {
    try {
      final parsed = jsonDecode(rawJson);
      return jsonEncode(parsed);
    } catch (_) {
      return rawJson;
    }
  }

  void _showSnack(BuildContext context, String msg) {
    showCopySnackbar(context, msg);
  }

  void _validateJson(BuildContext context) {
    try {
      jsonDecode(rawJson);
      _showSnack(context, 'Valid JSON');
    } catch (e) {
      _showSnack(context, 'Invalid JSON: $e');
    }
  }

  void _base64Decode(BuildContext context) {
    try {
      final decoded = utf8.decode(base64Decode(rawJson.trim()));
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Base64 Decoded'),
          content: SizedBox(
            width: 400,
            child: SelectableText(
              decoded,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: decoded));
                Navigator.pop(ctx);
                _showSnack(context, 'Copied');
              },
              child: const Text('Copy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (_) {
      _showSnack(context, 'Invalid Base64');
    }
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}
