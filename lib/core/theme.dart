import 'package:flutter/material.dart';

import 'constants.dart';

class AppTheme {
  AppTheme._();

  static const _radius = 8.0;

  static ThemeData get light => _baseTheme(false);

  static ThemeData get dark => _baseTheme(true);

  static ThemeData _baseTheme(bool isDark) {
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final card = isDark ? AppColors.darkCard : AppColors.lightCard;
    final divider = isDark ? AppColors.darkDivider : AppColors.lightDivider;
    final subtle = isDark ? AppColors.darkSubtle : AppColors.lightSubtle;
    final primary = isDark ? const Color(0xFF7ABABA) : const Color(0xFF4A8C8C);
    final onPrimary = isDark
        ? const Color(0xFF121218)
        : const Color(0xFFFFFFFF);
    final primaryContainer = isDark
        ? const Color(0xFF2D5555)
        : const Color(0xFFD4E8E8);
    final onPrimaryContainer = isDark
        ? const Color(0xFFD4E8E8)
        : const Color(0xFF1A3A3A);
    final secondary = isDark
        ? const Color(0xFFB5A394)
        : const Color(0xFF7A6B5E);
    final secondaryContainer = isDark
        ? const Color(0xFF3D3228)
        : const Color(0xFFE8DFD8);
    final onSecondaryContainer = isDark
        ? const Color(0xFFE8DFD8)
        : const Color(0xFF2A221A);

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: secondary,
        onSecondary: isDark ? const Color(0xFF1A1A26) : const Color(0xFFFFFFFF),
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        surface: surface,
        onSurface: isDark ? const Color(0xFFE8E8EE) : const Color(0xFF1A1A1A),
        surfaceContainerHighest: card,
        onSurfaceVariant: isDark
            ? const Color(0xFF9A9AB0)
            : const Color(0xFF6A6A7A),
        error: AppColors.error,
        onError: const Color(0xFFFFFFFF),
        outline: divider,
        outlineVariant: subtle,
      ),

      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: isDark
            ? const Color(0xFFE8E8EE)
            : const Color(0xFF1A1A1A),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.3,
          color: isDark ? const Color(0xFFE8E8EE) : const Color(0xFF1A1A1A),
        ),
      ),

      // Cards
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(_radius)),
          side: BorderSide(color: divider, width: 0.5),
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
      ),

      // Input fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: subtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: divider, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_radius),
          borderSide: BorderSide(color: primary),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        isDense: true,
        labelStyle: TextStyle(
          fontSize: 13,
          color: isDark ? const Color(0xFF9A9AB0) : const Color(0xFF6A6A7A),
        ),
        hintStyle: TextStyle(
          fontSize: 13,
          color: isDark ? const Color(0xFF6A6A7A) : const Color(0xFF9A9AB0),
        ),
      ),

      // Buttons
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_radius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),

      // Chips
      chipTheme: ChipThemeData(
        backgroundColor: subtle,
        labelStyle: TextStyle(
          fontSize: 13,
          color: isDark ? const Color(0xFFE8E8EE) : const Color(0xFF1A1A1A),
          fontWeight: FontWeight.w400,
        ),
        side: BorderSide(color: divider, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFF2A2A3A)
            : const Color(0xFF2A2A2A),
        contentTextStyle: const TextStyle(
          fontSize: 14,
          color: Color(0xFFFFFFFF),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
        ),
      ),

      // Divider
      dividerTheme: DividerThemeData(color: divider, thickness: 0.5, space: 1),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: divider, width: 0.5),
        ),
      ),

      // Bottom sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        ),
      ),

      // Popup menu
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_radius),
          side: BorderSide(color: divider, width: 0.5),
        ),
      ),

      // List tile
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        dense: true,
        titleTextStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: isDark ? const Color(0xFFE8E8EE) : const Color(0xFF1A1A1A),
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 12,
          color: isDark ? const Color(0xFF9A9AB0) : const Color(0xFF6A6A7A),
        ),
        iconColor: isDark ? const Color(0xFF9A9AB0) : const Color(0xFF6A6A7A),
      ),

      // Text theme
      textTheme: const TextTheme(
        titleSmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
        ),
        titleMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.15,
        ),
        bodyMedium: TextStyle(fontSize: 14, letterSpacing: 0.1),
        bodySmall: TextStyle(fontSize: 12, letterSpacing: 0.2),
      ),
    );
  }
}
