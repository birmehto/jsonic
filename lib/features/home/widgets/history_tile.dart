import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/history_entry.dart';
import '../../../providers/history_provider.dart';
import '../../viewer/providers/json_provider.dart';

class HistoryTile extends ConsumerWidget {
  const HistoryTile({super.key, required this.entry});
  final HistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          ref
              .read(jsonViewProvider.notifier)
              .loadFromText(entry.json, title: entry.title);
          context.push('/viewer');
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                entry.isFavorite ? Icons.star : Icons.description_outlined,
                size: 18,
                color: entry.isFavorite
                    ? const Color(0xFFD4A55A)
                    : cs.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).listTileTheme.titleTextStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.nodeCount} nodes',
                      style: Theme.of(context).listTileTheme.subtitleTextStyle,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  entry.isFavorite ? Icons.star : Icons.star_outline,
                  size: 18,
                  color: entry.isFavorite
                      ? const Color(0xFFD4A55A)
                      : cs.onSurfaceVariant,
                ),
                onPressed: () {
                  ref
                      .read(historyProvider.notifier)
                      .toggleFavorite(entry.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
