import 'dart:convert';

import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../data/history_entry.dart';

class HistoryNotifier extends StateNotifier<List<HistoryEntry>> {
  HistoryNotifier() : super([]) {
    _load();
  }

  static const _storageKey = 'jview_history';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final content = prefs.getString(_storageKey);
      if (content != null && content.isNotEmpty) {
        final list = (jsonDecode(content) as List)
            .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        state = list;
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(state.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void add(String json, {String? title}) {
    final entry = HistoryEntry(
      id: const Uuid().v4(),
      title: title ?? 'Untitled',
      json: json,
      timestamp: DateTime.now(),
    );
    state = [entry, ...state].take(50).toList();
    _save();
  }

  void remove(String id) {
    state = state.where((e) => e.id != id).toList();
    _save();
  }

  void toggleFavorite(String id) {
    state = state.map((e) {
      if (e.id == id) return e.copyWith(isFavorite: !e.isFavorite);
      return e;
    }).toList();
    _save();
  }

  void clearAll() {
    state = [];
    _save();
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, List<HistoryEntry>>((ref) {
      return HistoryNotifier();
    });
