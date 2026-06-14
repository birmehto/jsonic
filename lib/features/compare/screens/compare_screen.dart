import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/snackbar_helper.dart';
import '../../../core/widgets/stat_chip.dart';
import '../providers/compare_provider.dart';
import '../widgets/diff_view_widget.dart';

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  final _leftController = TextEditingController();
  final _rightController = TextEditingController();

  @override
  void dispose() {
    _leftController.dispose();
    _rightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(compareProvider.select((s) => s.error), (_, next) {
      if (next != null) showErrorSnackbar(context, next);
    });

    final state = ref.watch(compareProvider);
    final notifier = ref.read(compareProvider.notifier);
    final hasDiff = state.leftJson != null && state.rightJson != null;
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare JSONs'),
        actions: [
          if (hasDiff) ...[
            IconButton(
              icon: const Icon(Icons.unfold_more_outlined),
              tooltip: 'Expand All',
              onPressed: notifier.expandAll,
            ),
            IconButton(
              icon: const Icon(Icons.unfold_less_outlined),
              tooltip: 'Collapse All',
              onPressed: notifier.collapseAll,
            ),
          ],
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            tooltip: 'Clear',
            onPressed: () {
              _leftController.clear();
              _rightController.clear();
              notifier.clear();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (state.error != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: cs.error.withValues(alpha: 0.08),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: cs.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.error!,
                      style: TextStyle(color: cs.error, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: hasDiff
                ? DiffTreeWidget(
                    root: state.diffRoot!,
                    expandedPaths: state.expandedPaths,
                    onToggle: notifier.toggleExpand,
                  )
                : isWide
                ? _buildSideBySideInput()
                : _buildStackedInput(),
          ),
          if (hasDiff) _buildStatusBar(state, isWide),
        ],
      ),
    );
  }

  Widget _buildSideBySideInput() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _buildInputSection(
              label: 'Left JSON',
              controller: _leftController,
              side: 'left',
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildInputSection(
              label: 'Right JSON',
              controller: _rightController,
              side: 'right',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStackedInput() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInputSection(
            label: 'Left JSON',
            controller: _leftController,
            side: 'left',
          ),
          const SizedBox(height: 16),
          _buildInputSection(
            label: 'Right JSON',
            controller: _rightController,
            side: 'right',
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection({
    required String label,
    required TextEditingController controller,
    required String side,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _paste(side),
                  icon: const Icon(Icons.content_paste_outlined, size: 16),
                  label: const Text('Paste', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _pickFile(side),
                  icon: const Icon(Icons.folder_open_outlined, size: 16),
                  label: const Text('File', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'Paste or type JSON...',
                contentPadding: EdgeInsets.all(12),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              onChanged: (text) => _onTextChanged(side, text),
            ),
          ],
        ),
      ),
    );
  }

  void _onTextChanged(String side, String text) {
    if (side == 'left') {
      ref.read(compareProvider.notifier).loadLeft(text);
    } else {
      ref.read(compareProvider.notifier).loadRight(text);
    }
  }

  void _paste(String side) {
    Clipboard.getData(Clipboard.kTextPlain).then((data) {
      final text = data?.text;
      if (text != null && text.isNotEmpty) {
        if (side == 'left') {
          _leftController.text = text;
        } else {
          _rightController.text = text;
        }
        _onTextChanged(side, text);
      }
    });
  }

  Future<void> _pickFile(String side) async {
    try {
      final result = await FilePicker.pickFiles();
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);
      if (side == 'left') {
        _leftController.text = content;
      } else {
        _rightController.text = content;
      }
      _onTextChanged(side, content);
    } catch (e) {
      if (mounted) {
        showErrorSnackbar(context, 'Error: $e');
      }
    }
  }

  Widget _buildStatusBar(CompareState state, bool isWide) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant, width: 0.5)),
      ),
      child: isWide
          ? Row(
              children: [
                StatChip(
                  '${state.changeCount} changes',
                  icon: Icons.compare_arrows_outlined,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 16),
                const StatChip(
                  'Same',
                  icon: Icons.check_circle_outlined,
                  color: Color(0xFF6AAB6A),
                ),
                const SizedBox(width: 8),
                const StatChip(
                  'Added',
                  icon: Icons.add_circle_outlined,
                  color: Color(0xFF6AAB6A),
                ),
                const SizedBox(width: 8),
                const StatChip(
                  'Removed',
                  icon: Icons.remove_circle_outlined,
                  color: Color(0xFFC97070),
                ),
                const SizedBox(width: 8),
                const StatChip(
                  'Modified',
                  icon: Icons.edit_outlined,
                  color: Color(0xFFD4A55A),
                ),
              ],
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  StatChip(
                    '${state.changeCount} changes',
                    icon: Icons.compare_arrows_outlined,
                    color: cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  const StatChip(
                    'Same',
                    icon: Icons.check_circle_outlined,
                    color: Color(0xFF6AAB6A),
                  ),
                  const SizedBox(width: 8),
                  const StatChip(
                    'Added',
                    icon: Icons.add_circle_outlined,
                    color: Color(0xFF6AAB6A),
                  ),
                  const SizedBox(width: 8),
                  const StatChip(
                    'Removed',
                    icon: Icons.remove_circle_outlined,
                    color: Color(0xFFC97070),
                  ),
                  const SizedBox(width: 8),
                  const StatChip(
                    'Modified',
                    icon: Icons.edit_outlined,
                    color: Color(0xFFD4A55A),
                  ),
                ],
              ),
            ),
    );
  }
}
