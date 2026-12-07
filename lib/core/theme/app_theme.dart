import 'package:material_ui/material_ui.dart';

/// Palet CampusQueue, mengikuti gaya portal OCW kampus:
/// hero biru tua ke biru langit, tombol teal, aksen kuning.
class AppColors {
  static const navy = Color(0xFF0B3D6E);
  static const blue = Color(0xFF1777B8);
  static const sky = Color(0xFF29B6F6);
  static const skyTint = Color(0xFFEAF6FD);
  static const teal = Color(0xFF17A2B8);
  static const tealDark = Color(0xFF0E7C90);
  static const yellow = Color(0xFFF5B731);

  static const background = Color(0xFFEEF1F5);
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFE8ECF1);
  static const lineSoft = Color(0xFFF0F3F7);
  static const field = Color(0xFFD7DEE7);

  static const ink = Color(0xFF1E293B);
  static const textBody = Color(0xFF3B4A5C);
  static const textMuted = Color(0xFF5B6B7F);
  static const textFaint = Color(0xFF8392A5);
  static const onHero = Color(0xFFE3EEF9);

  static const success = Color(0xFF15803D);
  static const successDot = Color(0xFF22C55E);
  static const danger = Color(0xFFB42318);
  static const dangerLine = Color(0xFFF3C4C4);
}

/// Dekorasi yang dipakai berulang di beberapa halaman.
class AppDecor {
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.navy, AppColors.blue, AppColors.sky],
    stops: [0.0, 0.58, 1.0],
  );

  static const radiusCard = 22.0;
  static const radiusControl = 12.0;
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      secondary: AppColors.sky,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDecor.radiusCard),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDecor.radiusControl),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDecor.radiusControl),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        hintStyle: const TextStyle(color: AppColors.textFaint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDecor.radiusControl),
          borderSide: const BorderSide(color: AppColors.field),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDecor.radiusControl),
          borderSide: const BorderSide(color: AppColors.field),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDecor.radiusControl),
          borderSide: const BorderSide(color: AppColors.teal, width: 1.6),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
