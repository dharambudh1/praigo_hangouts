// Purpose: Design tokens, color palette, typography, and Material 3 theme inspired by ionio.ai.
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Exact design tokens extracted from https://www.ionio.ai:
/// pure white + warm cream surfaces, espresso-obsidian ink (#17160F),
/// Playfair Display serif headings, Inter body, JetBrains Mono eyebrows/badges,
/// and signature #F6C90E / #FFEFAB yellow highlights.
abstract final class AppColors {
  // Clean pure white/neutral surfaces (no yellow background cast)
  static const Color canvas = Color(0xFFFAFAFA);
  static const Color outerBackdrop = Color(0xFFF4F4F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFFF4F4F5);
  static const Color border = Color(0xFFE4E4E7);

  // Warm espresso ink & muted gold/sand accents
  static const Color primary = Color(0xFF17160F);
  static const Color primarySoft = Color(0xFFF4F4F5);
  static const Color accentYellow = Color(0xFFE6D29E);
  static const Color highlight = Color(0xFFF3EAD3);
  static const Color gold = Color(0xFF9C7B3B);

  // Muted semantic status colors
  static const Color success = Color(0xFF2D5A3D);
  static const Color successSoft = Color(0xFFEDF3EC);
  static const Color urgency = Color(0xFF6B5324);
  static const Color urgencySoft = Color(0xFFF3EAD3);

  // Typography hierarchy
  static const Color text = Color(0xFF17160F);
  static const Color textSub = Color(0xFF52525B);
  static const Color textMuted = Color(0xFF71717A);

  // Disabled / full & destructive states
  static const Color fullBg = Color(0xFFF4F4F5);
  static const Color fullText = Color(0xFF71717A);
  static const Color danger = Color(0xFF9B2C2C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
}

/// Editorial serif heading style (Playfair Display) matching ionio.ai H1/H2.
TextStyle ionioHeading({double size = 24, FontWeight weight = FontWeight.w600, Color color = AppColors.text}) =>
    GoogleFonts.playfairDisplay(fontSize: size, fontWeight: weight, color: color, height: 1.2);

/// Monospace eyebrow/badge style (JetBrains Mono) matching ionio.ai eyebrows.
TextStyle ionioMono({double size = 11.5, FontWeight weight = FontWeight.w500, Color color = AppColors.textSub, double letterSpacing = 0.4}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color, letterSpacing: letterSpacing);

/// Builds the app-wide Material 3 theme using ionio.ai's real palette & fonts.
ThemeData buildAppTheme() {
  final baseText = GoogleFonts.interTextTheme();
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.canvas,
    textTheme: baseText.copyWith(
      headlineSmall: ionioHeading(size: 26),
      titleMedium: ionioHeading(size: 17),
      bodyMedium: GoogleFonts.inter(fontSize: 14, color: AppColors.textSub),
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      side: const BorderSide(color: AppColors.border),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      labelPadding: const EdgeInsets.only(left: 4, right: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSub),
      secondaryLabelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accentYellow,
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.2),
        disabledBackgroundColor: AppColors.fullBg,
        disabledForegroundColor: AppColors.fullText,
        textStyle: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border),
        textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      contentTextStyle: GoogleFonts.inter(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: ionioHeading(size: 21),
      contentTextStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.textSub, height: 1.4),
    ),
    timePickerTheme: const TimePickerThemeData(
      backgroundColor: AppColors.surface,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.4)),
    ),
  );
}
