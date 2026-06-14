import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants.dart';
import '../../../data/theme_presets.dart';
import '../../../providers/history_provider.dart';
import '../../../providers/json_settings_provider.dart';
import '../../../providers/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final jsonSettings = ref.watch(jsonSettingsProvider);
    final history = ref.watch(historyProvider);
    final isWide = MediaQuery.of(context).size.width >= 600;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: SizedBox(
          width: isWide ? 600 : null,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              const _SectionHeader(title: 'Appearance'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Theme',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (v) =>
                            ref.read(themeModeProvider.notifier).state =
                                v.first,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const _SectionHeader(title: 'JSON Viewer'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Syntax Theme',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ThemeSelector(
                        current: jsonSettings.theme,
                        onChanged: (t) =>
                            ref.read(jsonSettingsProvider.notifier).setTheme(t),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Font Size',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.text_fields_outlined,
                            size: 18,
                            color: cs.onSurfaceVariant,
                          ),
                          Expanded(
                            child: Slider(
                              value: jsonSettings.fontSize,
                              min: 8,
                              max: 32,
                              divisions: 24,
                              label: '${jsonSettings.fontSize.toInt()}',
                              onChanged: (v) => ref
                                  .read(jsonSettingsProvider.notifier)
                                  .setFontSize(v),
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '${jsonSettings.fontSize.toInt()}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Indent Size',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 2, label: Text('2')),
                          ButtonSegment(value: 4, label: Text('4')),
                          ButtonSegment(value: 8, label: Text('8')),
                        ],
                        selected: {jsonSettings.indentSize},
                        onSelectionChanged: (v) => ref
                            .read(jsonSettingsProvider.notifier)
                            .setIndentSize(v.first),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Word Wrap'),
                        subtitle: Text(
                          'Wrap long lines in raw JSON view',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        value: jsonSettings.wordWrap,
                        onChanged: (v) => ref
                            .read(jsonSettingsProvider.notifier)
                            .setWordWrap(v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const _SectionHeader(title: 'Data'),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.history_outlined, color: cs.primary),
                      title: const Text('History'),
                      subtitle: Text('${history.length} entries'),
                      trailing: const Icon(Icons.chevron_right_outlined),
                      onTap: () => Navigator.pop(context),
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: cs.outlineVariant,
                    ),
                    ListTile(
                      leading: Icon(Icons.delete_outlined, color: cs.error),
                      title: const Text('Clear all history'),
                      enabled: history.isNotEmpty,
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Clear history?'),
                            content: const Text('This cannot be undone.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  ref.read(historyProvider.notifier).clearAll();
                                  Navigator.pop(ctx);
                                },
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const _SectionHeader(title: 'About'),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.appName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.appTagline,
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'v1.0.0',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({required this.current, required this.onChanged});
  final ThemePreset current;
  final ValueChanged<ThemePreset> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: ThemePresets.all.map((theme) {
        final selected = theme.name == current.name;
        return ChoiceChip(
          label: Text(theme.name, style: const TextStyle(fontSize: 12)),
          selected: selected,
          onSelected: (_) => onChanged(theme),
        );
      }).toList(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
