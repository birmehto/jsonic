import 'package:flutter/material.dart';

class JsonSearchBar extends StatefulWidget {
  const JsonSearchBar({
    super.key,
    required this.controller,
    required this.matchCount,
    required this.currentIndex,
    this.showReplace = false,
    this.replaceController,
    this.onChanged,
    required this.onNext,
    required this.onPrevious,
    this.onReplace,
    this.onToggleReplace,
    required this.onClose,
  });
  final TextEditingController controller;
  final int matchCount;
  final int currentIndex;
  final bool showReplace;
  final TextEditingController? replaceController;
  final ValueChanged<String>? onChanged;
  final VoidCallback onNext;
  final VoidCallback onPrevious;
  final VoidCallback? onReplace;
  final VoidCallback? onToggleReplace;
  final VoidCallback onClose;

  @override
  State<JsonSearchBar> createState() => _JsonSearchBarState();
}

class _JsonSearchBarState extends State<JsonSearchBar> {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(color: cs.outlineVariant, width: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12, 6, 12, widget.showReplace ? 0 : 6),
            child: Row(
              children: [
                Icon(
                  Icons.search_outlined,
                  size: 18,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    autofocus: true,
                    onChanged: widget.onChanged,
                    decoration: const InputDecoration(
                      hintText: 'Search keys and values...',
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                if (widget.matchCount > 0) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${widget.currentIndex + 1}/${widget.matchCount}',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_up, size: 20),
                    onPressed: widget.matchCount > 0 ? widget.onPrevious : null,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                    onPressed: widget.matchCount > 0 ? widget.onNext : null,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                IconButton(
                  icon: const Icon(Icons.close_outlined, size: 20),
                  onPressed: widget.onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ),
          ),
          if (widget.showReplace)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Row(
                children: [
                  Icon(
                    Icons.find_replace_outlined,
                    size: 20,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: widget.replaceController,
                      decoration: const InputDecoration(
                        hintText: 'Replace with...',
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 28,
                    child: FilledButton.icon(
                      onPressed: widget.onReplace,
                      icon: const Icon(Icons.swap_horiz, size: 14),
                      label: const Text(
                        'Replace',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
