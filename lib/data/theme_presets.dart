class ThemePreset {
  const ThemePreset({
    required this.name,
    required this.keyColor,
    required this.stringColor,
    required this.numberColor,
    required this.booleanColor,
    required this.nullColor,
    required this.punctuationColor,
  });
  final String name;
  final int keyColor;
  final int stringColor;
  final int numberColor;
  final int booleanColor;
  final int nullColor;
  final int punctuationColor;
}

class ThemePresets {
  static const vsCode = ThemePreset(
    name: 'VS Code',
    keyColor: 0xFF569CD6,
    stringColor: 0xFFCE9178,
    numberColor: 0xFFB5CEA8,
    booleanColor: 0xFF569CD6,
    nullColor: 0xFF808080,
    punctuationColor: 0xFFD4D4D4,
  );

  static const monokai = ThemePreset(
    name: 'Monokai',
    keyColor: 0xFFA6E22E,
    stringColor: 0xFFE6DB74,
    numberColor: 0xFFAE81FF,
    booleanColor: 0xFFA6E22E,
    nullColor: 0xFF888888,
    punctuationColor: 0xFFF8F8F2,
  );

  static const solarized = ThemePreset(
    name: 'Solarized',
    keyColor: 0xFF268BD2,
    stringColor: 0xFF2AA198,
    numberColor: 0xFFDC322F,
    booleanColor: 0xFF268BD2,
    nullColor: 0xFF839496,
    punctuationColor: 0xFF93A1A1,
  );

  static const github = ThemePreset(
    name: 'GitHub',
    keyColor: 0xFF0550AE,
    stringColor: 0xFF0A3069,
    numberColor: 0xFF0550AE,
    booleanColor: 0xFFCF222E,
    nullColor: 0xFF6E7781,
    punctuationColor: 0xFF24292F,
  );

  static const oneDark = ThemePreset(
    name: 'One Dark',
    keyColor: 0xFF61AFEF,
    stringColor: 0xFF98C379,
    numberColor: 0xFFD19A66,
    booleanColor: 0xFF61AFEF,
    nullColor: 0xFF636D83,
    punctuationColor: 0xFFABB2BF,
  );

  static const scandi = ThemePreset(
    name: 'Scandi',
    keyColor: 0xFF4A8C8C,
    stringColor: 0xFFC4A882,
    numberColor: 0xFF7AAB7A,
    booleanColor: 0xFF6A9FB5,
    nullColor: 0xFF8A8A9A,
    punctuationColor: 0xFFB0B0C0,
  );

  static const all = [scandi, vsCode, monokai, solarized, github, oneDark];
}
