import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/theme_presets.dart';

class JsonSettings {
  const JsonSettings({
    this.themeName = 'Scandi',
    this.fontSize = 13.0,
    this.indentSize = 2,
    this.wordWrap = false,
  });

  final String themeName;
  final double fontSize;
  final int indentSize;
  final bool wordWrap;

  ThemePreset get theme =>
      ThemePresets.all.where((t) => t.name == themeName).firstOrNull ??
      ThemePresets.scandi;

  JsonSettings copyWith({
    String? themeName,
    double? fontSize,
    int? indentSize,
    bool? wordWrap,
  }) {
    return JsonSettings(
      themeName: themeName ?? this.themeName,
      fontSize: fontSize ?? this.fontSize,
      indentSize: indentSize ?? this.indentSize,
      wordWrap: wordWrap ?? this.wordWrap,
    );
  }
}

class JsonSettingsNotifier extends StateNotifier<JsonSettings> {
  JsonSettingsNotifier() : super(const JsonSettings()) {
    _load();
  }

  static const _prefix = 'jview_json_settings';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = JsonSettings(
        themeName: prefs.getString('${_prefix}_theme') ?? 'Scandi',
        fontSize: prefs.getDouble('${_prefix}_fontSize') ?? 13.0,
        indentSize: prefs.getInt('${_prefix}_indentSize') ?? 2,
        wordWrap: prefs.getBool('${_prefix}_wordWrap') ?? false,
      );
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${_prefix}_theme', state.themeName);
      await prefs.setDouble('${_prefix}_fontSize', state.fontSize);
      await prefs.setInt('${_prefix}_indentSize', state.indentSize);
      await prefs.setBool('${_prefix}_wordWrap', state.wordWrap);
    } catch (_) {}
  }

  void setTheme(ThemePreset theme) {
    state = state.copyWith(themeName: theme.name);
    _save();
  }

  void setFontSize(double size) {
    state = state.copyWith(fontSize: size.clamp(8.0, 32.0));
    _save();
  }

  void setIndentSize(int size) {
    state = state.copyWith(indentSize: size.clamp(2, 8));
    _save();
  }

  // ignore: avoid_positional_boolean_parameters
  void setWordWrap(bool value) {
    state = state.copyWith(wordWrap: value);
    _save();
  }
}

final jsonSettingsProvider =
    StateNotifierProvider<JsonSettingsNotifier, JsonSettings>((ref) {
      return JsonSettingsNotifier();
    });
