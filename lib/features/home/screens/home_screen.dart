import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../core/snackbar_helper.dart';
import '../../../providers/history_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../viewer/providers/json_provider.dart';
import '../widgets/api_dialog.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(jsonViewProvider.select((s) => s.error), (_, next) {
      if (next != null) showErrorSnackbar(context, next);
    });

    final isLoading = ref.watch(
      jsonViewProvider.select((s) => s.isLoading),
    );
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined),
            tooltip: 'History',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: () {
              final current = ref.read(themeModeProvider);
              ref.read(themeModeProvider.notifier).state =
                  current == ThemeMode.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (isWide)
            _buildWideActions(ref)
          else
            _buildNarrowActions(ref, context),
          if (isLoading)
            Container(
              color: cs.surface.withValues(alpha: 0.7),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNarrowActions(WidgetRef ref, BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.data_object_outlined, size: 48, color: cs.primary),
            const SizedBox(height: 8),
            Text(
              AppStrings.appTagline,
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 15),
            ),
            const SizedBox(height: 32),
            _ActionButton(
              icon: Icons.folder_open_outlined,
              label: AppStrings.openFile,
              onTap: () => _openFile(ref),
            ),
            const SizedBox(height: 12),
            _ActionButton(
              icon: Icons.content_paste_outlined,
              label: AppStrings.fromClipboard,
              onTap: () => _fromClipboard(ref),
            ),
            const SizedBox(height: 12),
            _ActionButton(
              icon: Icons.link_outlined,
              label: AppStrings.fromApi,
              onTap: () => _fromUrl(context, ref),
            ),
            const SizedBox(height: 12),
            _ActionButton(
              icon: Icons.edit_note_outlined,
              label: AppStrings.enterJson,
              onTap: () => _enterJson(context, ref),
            ),
            const SizedBox(height: 12),
            _ActionButton(
              icon: Icons.compare_arrows_outlined,
              label: AppStrings.compare,
              onTap: () => context.push('/compare'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWideActions(WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.data_object_outlined, size: 56, color: cs.primary),
            const SizedBox(height: 12),
            Text(
              AppStrings.appTagline,
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 16),
            ),
            const SizedBox(height: 40),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              alignment: WrapAlignment.center,
              children: [
                _ActionCard(
                  icon: Icons.folder_open_outlined,
                  label: AppStrings.openFile,
                  description: 'Browse your file system',
                  onTap: () => _openFile(ref),
                ),
                _ActionCard(
                  icon: Icons.content_paste_outlined,
                  label: AppStrings.fromClipboard,
                  description: 'Paste from your clipboard',
                  onTap: () => _fromClipboard(ref),
                ),
                _ActionCard(
                  icon: Icons.link_outlined,
                  label: AppStrings.fromApi,
                  description: 'Fetch from a URL endpoint',
                  onTap: () => _fromUrl(context, ref),
                ),
                _ActionCard(
                  icon: Icons.edit_note_outlined,
                  label: AppStrings.enterJson,
                  description: 'Type or paste JSON manually',
                  onTap: () => _enterJson(context, ref),
                ),
                _ActionCard(
                  icon: Icons.compare_arrows_outlined,
                  label: AppStrings.compare,
                  description: 'Diff two JSON documents',
                  onTap: () => context.push('/compare'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  ColorScheme get cs => Theme.of(context).colorScheme;

  Future<void> _openFile(WidgetRef ref) async {
    await ref.read(jsonViewProvider.notifier).loadFromFile();
    if (!mounted) return;
    _navigateToViewer(ref);
  }

  Future<void> _fromClipboard(WidgetRef ref) async {
    await ref.read(jsonViewProvider.notifier).loadFromClipboard();
    if (!mounted) return;
    _navigateToViewer(ref);
  }

  void _fromUrl(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => ApiDialog(
        onFetch: (url, method, headers, body) {
          Navigator.pop(ctx);
          ref
              .read(jsonViewProvider.notifier)
              .loadFromUrl(url, method: method, headers: headers, body: body)
              .then((_) {
            if (!mounted) return;
            _navigateToViewer(ref);
          });
        },
      ),
    );
  }

  void _enterJson(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.enterJson),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: AppStrings.pasteJsonHere,
            ),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              final beautified = _tryBeautify(controller.text);
              ref
                  .read(jsonViewProvider.notifier)
                  .loadFromText(beautified, title: 'Pasted');
              _navigateToViewer(ref);
            },
            child: const Text('View'),
          ),
        ],
      ),
    );
  }

  String _tryBeautify(String text) {
    try {
      final parsed = jsonDecode(text);
      return const JsonEncoder.withIndent('  ').convert(parsed);
    } catch (_) {
      return text;
    }
  }

  void _navigateToViewer(WidgetRef ref) {
    final state = ref.read(jsonViewProvider);
    if (state.error != null || state.roots.isEmpty) return;

    ref
        .read(historyProvider.notifier)
        .add(state.rawJson, title: state.sourceTitle);

    ref
        .read(jsonViewProvider.notifier)
        .openTab(state.rawJson, state.sourceTitle ?? 'Untitled');

    context.push('/viewer');
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 200,
      height: 160,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 28, color: cs.primary),
                const SizedBox(height: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 280,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontSize: 14)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          side: BorderSide(color: cs.outlineVariant),
        ),
      ),
    );
  }
}
