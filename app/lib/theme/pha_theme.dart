import 'package:flutter/material.dart';

/// Meta-inspired clean consumer health design tokens:
/// crisp #F0F2F5 canvas, #FFFFFF elevated cards with #E4E6EB hairlines,
/// and #0866FF / #0D9488 medical-teal accents.
class PhaColors {
  PhaColors._();

  // Overlays & dark surfaces
  static const Color protoBar = Color(0xFF1C1E21);
  static const Color overlayDark = Color(0xFF242526);

  // Canvas & surfaces (Meta-style cool neutral)
  static const Color outerBackdrop = Color(0xFFE9ECEF);
  static const Color background = Color(0xFFF0F2F5);
  static const Color surfaceMuted = Color(0xFFF0F2F5);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE4E6EB);

  // Brand gradients & accents
  static const Color skyBlue = Color(0xFF0866FF);
  static const Color medicalTeal = Color(0xFF0D9488);
  static const Color brightTeal = Color(0xFF14B8A6);
  static const Color accentBlue = Color(0xFF0866FF);
  static const Color deepBlue = Color(0xFF1877F2);

  // Text (Meta-grade high contrast)
  static const Color textPrimary = Color(0xFF050505);
  static const Color textSecondary = Color(0xFF3A3B3C);
  static const Color textMuted = Color(0xFF65676B);

  // Semantic / Status
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldBg = Color(0xFFE6F7F0);
  static const Color emeraldText = Color(0xFF057A55);

  static const Color crimson = Color(0xFFE41E3F);
  static const Color crimsonBg = Color(0xFFFDE8EC);
  static const Color crimsonText = Color(0xFFC81E3A);

  // Sleep stages
  static const Color sleepDeep = Color(0xFF4F46E5);
  static const Color sleepRem = Color(0xFF0EA5E9);
  static const Color sleepLight = Color(0xFFCED0D4);

  // Soft tinted tiles
  static const Color pastelPinkBg = Color(0xFFFDF2F4);
  static const Color pastelAmberBg = Color(0xFFFEF7E6);
  static const Color pastelBlueBg = Color(0xFFE7F3FF);
  static const Color pastelMintBg = Color(0xFFE6F7F0);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0866FF), Color(0xFF0D9488)],
  );
}

class PhaTheme {
  PhaTheme._();

  static ThemeData build({required bool elderMode}) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: PhaColors.accentBlue,
        surface: PhaColors.background,
      ),
      scaffoldBackgroundColor: PhaColors.background,
    );

    return base.copyWith(
      textTheme: (elderMode
              ? Typography.material2021().black.apply(
                    bodyColor: PhaColors.textPrimary,
                    displayColor: PhaColors.textPrimary,
                    fontSizeFactor: 1.15,
                  )
              : base.textTheme.apply(
                  bodyColor: PhaColors.textPrimary,
                  displayColor: PhaColors.textPrimary,
                ))
          .copyWith(
            titleLarge: const TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: PhaColors.textPrimary,
            ),
            titleMedium: const TextStyle(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: PhaColors.textPrimary,
            ),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: PhaColors.card,
        foregroundColor: PhaColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: PhaColors.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
      ),
      cardTheme: CardThemeData(
        color: PhaColors.card,
        elevation: 0.4,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: PhaColors.border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PhaColors.border,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
