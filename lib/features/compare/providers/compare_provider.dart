import 'dart:convert';

import 'package:flutter_riverpod/legacy.dart';

import '../../../data/json_diff.dart';

class CompareState {
  const CompareState({
    this.leftJson,
    this.rightJson,
    this.leftTitle,
    this.rightTitle,
    this.diffRoot,
    this.expandedPaths = const {},
    this.changeCount = 0,
    this.error,
  });
  final String? leftJson;
  final String? rightJson;
  final String? leftTitle;
  final String? rightTitle;
  final DiffNode? diffRoot;
  final Set<String> expandedPaths;
  final int changeCount;
  final String? error;

  CompareState copyWith({
    String? leftJson,
    String? rightJson,
    String? leftTitle,
    String? rightTitle,
    DiffNode? diffRoot,
    Set<String>? expandedPaths,
    int? changeCount,
    bool clearError = false,
    String? error,
  }) {
    return CompareState(
      leftJson: leftJson ?? this.leftJson,
      rightJson: rightJson ?? this.rightJson,
      leftTitle: leftTitle ?? this.leftTitle,
      rightTitle: rightTitle ?? this.rightTitle,
      diffRoot: diffRoot ?? this.diffRoot,
      expandedPaths: expandedPaths ?? this.expandedPaths,
      changeCount: changeCount ?? this.changeCount,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class CompareNotifier extends StateNotifier<CompareState> {
  CompareNotifier() : super(const CompareState());

  void loadLeft(String text, {String? title}) {
    try {
      jsonDecode(text);
      state = state.copyWith(
        leftJson: text,
        leftTitle: title,
        clearError: true,
      );
      _computeDiff();
    } catch (e) {
      state = state.copyWith(error: 'Invalid Left JSON');
    }
  }

  void loadRight(String text, {String? title}) {
    try {
      jsonDecode(text);
      state = state.copyWith(
        rightJson: text,
        rightTitle: title,
        clearError: true,
      );
      _computeDiff();
    } catch (e) {
      state = state.copyWith(error: 'Invalid Right JSON');
    }
  }

  void _computeDiff() {
    if (state.leftJson == null || state.rightJson == null) return;
    try {
      final left = jsonDecode(state.leftJson!);
      final right = jsonDecode(state.rightJson!);
      final diff = JsonDiffer.diff(left, right);

      int changes = 0;
      void count(DiffNode n) {
        if (n.type != DiffType.same) changes++;
        for (final c in n.children) {
          count(c);
        }
      }
      count(diff);

      state = state.copyWith(
        diffRoot: diff,
        changeCount: changes,
        expandedPaths: {diff.path},
      );
    } catch (e) {
      state = state.copyWith(error: 'Diff computation failed: $e');
    }
  }

  void toggleExpand(String path) {
    final expanded = Set<String>.from(state.expandedPaths);
    if (expanded.contains(path)) {
      expanded.remove(path);
    } else {
      expanded.add(path);
    }
    state = state.copyWith(expandedPaths: expanded);
  }

  void expandAll() {
    if (state.diffRoot == null) return;
    final all = <String>{};
    void walk(DiffNode n) {
      if (n.isExpandable) {
        all.add(n.path);
        for (final c in n.children) {
          walk(c);
        }
      }
    }
    walk(state.diffRoot!);
    state = state.copyWith(expandedPaths: all);
  }

  void collapseAll() {
    state = state.copyWith(expandedPaths: {});
  }

  void clear() {
    state = const CompareState();
  }
}

final compareProvider =
    StateNotifierProvider<CompareNotifier, CompareState>(
  (ref) => CompareNotifier(),
);
