// lib/core/theme/vanguard_theme.dart
import 'package:flutter/material.dart';

class VanguardColors {
  static const Color surface0 = Color(0xFF0F0F0F);
  static const Color surface1 = Color(0xFF1C1C1C);
  static const Color surface2 = Color(0xFF262626);
  static const Color borderSubtle = Color(0xFF2C2C2C);

  static const Color primary = Color(0xFF4DA6FF);
  static const Color onPrimary = Color(0xFF0F0F0F);

  static const Color success = Color(0xFF81C784);
  static const Color onSuccess = Color(0xFF0F0F0F);

  static const Color warning = Color(0xFFFFB74D);
  static const Color onWarning = Color(0xFF0F0F0F);

  static const Color danger = Color(0xFFE57373);
  static const Color onDanger = Color(0xFF0F0F0F);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textMuted = Color(0xFF9E9E9E);
}

class VanguardTheme {
  static ThemeData build() {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: VanguardColors.surface0,
      colorScheme: const ColorScheme.dark(
        primary: VanguardColors.primary,
        onPrimary: VanguardColors.onPrimary,
        secondary: VanguardColors.success,
        onSecondary: VanguardColors.onSuccess,
        surface: VanguardColors.surface1,
        onSurface: VanguardColors.textPrimary,
        error: VanguardColors.danger,
        onError: VanguardColors.onDanger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: VanguardColors.textPrimary),
        titleTextStyle: TextStyle(
          fontWeight: FontWeight.w600,
          letterSpacing: 1.1,
          color: VanguardColors.textPrimary,
          fontSize: 20,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: VanguardColors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: VanguardColors.surface1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static BoxDecoration cardDecoration({
    Color? color,
    Color? borderColor,
    double radius = 16,
  }) {
    return BoxDecoration(
      color: color ?? VanguardColors.surface1,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? VanguardColors.borderSubtle,
        width: 1,
      ),
    );
  }

  static InputDecoration inputDecoration({
    required String label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: VanguardColors.textSecondary),
      hintStyle: const TextStyle(color: VanguardColors.textMuted),
      filled: true,
      fillColor: VanguardColors.surface0,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VanguardColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VanguardColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VanguardColors.danger, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: VanguardColors.danger, width: 1.5),
      ),
    );
  }

  static ButtonStyle primaryButtonStyle({Color? backgroundColor}) {
    return ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      minimumSize: const Size(48, 52),
      backgroundColor: backgroundColor ?? VanguardColors.primary,
      foregroundColor: VanguardColors.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }

  static ButtonStyle secondaryButtonStyle() {
    return ElevatedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      minimumSize: const Size(48, 52),
      backgroundColor: VanguardColors.surface2,
      foregroundColor: VanguardColors.textPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: VanguardColors.borderSubtle),
      ),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
  }

  static Widget sheetDragHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade600,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
