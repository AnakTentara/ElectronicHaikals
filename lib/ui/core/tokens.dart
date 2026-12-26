import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fibonacci spacing sequence (dp) for disciplined visual rhythm.
abstract final class Fib {
  static const double f2 = 2.0;
  static const double f3 = 3.0;
  static const double f5 = 5.0;
  static const double f8 = 8.0;
  static const double f13 = 13.0;
  static const double f21 = 21.0;
  static const double f34 = 34.0;
  static const double f55 = 55.0;
  static const double f89 = 89.0;
  static const double f144 = 144.0;
}

/// Golden Ratio (phi = 1.618...) proportions and typography ratios.
abstract final class Phi {
  static const double ratio = 1.61803398875;
  static const double inverse = 0.61803398875; // 61.8%
  static const double minor = 0.38196601125;   // 38.2%
  static const int majorFlex = 618;
  static const int minorFlex = 382;
  static const double lineHeight = 1.618;
}

/// Thumb Theory ergonomics: reachable bottom zones & comfortable touch targets.
abstract final class ThumbRule {
  static const double minTarget = 48.0;
  static const double comfortable = 55.0; // Fib 55
  static const double dockHeight = 68.0;
  static const double dockMargin = 13.0;  // Fib 13
  /// Puncak _CenterFinanceOrb (13 bottom margin + 10 orb offset + 56 circle + 3 gap + 14 label) = ~96dp.
  static const double dockTopClearance = 104.0;
  static const double ctaAboveDock = dockTopClearance + 14.0; // 118dp aman di atas orb tengah
}

/// 60-30-10 Warm Claymorphism 2.0 Palette:
/// - 60% Warm Cream Paper (Light, default) / Warm Espresso Slate (Dark)
/// - 30% Elevated Tactile Clay Cards & Soft Inset Wells
/// - 10% Warm Cobalt Blue (#2563EB) with subtle 2% Gradient-to-Red signature (#DC2626)
abstract final class AppColors {
  // 10% Accent: Warm Cobalt Blue + 2% subtle crimson-red kiss matching haikaldev.png
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDeep = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySoftLight = Color(0xFFDBEAFE);
  static const Color primarySoftDark = Color(0xFF1B2B4B);
  static const Color primaryInkLight = Color(0xFF1E40AF);
  static const Color primaryInkDark = Color(0xFF93C5FD);

  // Subtle 2% Red accent partner (matched to Haikal's hoodie/corner stripes in haikaldev.png)
  static const Color redKiss = Color(0xFFDC2626);
  static const Color redKissSoft = Color(0xFFEF4444);

  // Semantic accents (softened & high contrast against warm clay)
  static const Color violet = Color(0xFF6366F1);
  static const Color violetLight = Color(0xFF818CF8);
  static const Color teal = Color(0xFF0284C7);
  static const Color pink = Color(0xFFE11D48);
  static const Color emerald = Color(0xFF16A34A);
  static const Color emeraldSoftLight = Color(0xFFDCFCE7);
  static const Color emeraldSoftDark = Color(0xFF12351F);
  static const Color amber = Color(0xFFD97706);
  static const Color rose = Color(0xFFDC2626);
  static const Color roseSoftLight = Color(0xFFFEE2E2);
  static const Color roseSoftDark = Color(0xFF3D1717);

  // 60% / 30% Light Mode (Default) — Warm Cream Paper matching Ruang Cerita comfort
  static const Color lightBg = Color(0xFFF4F1EE);
  static const Color lightBg2 = Color(0xFFEDE7E1);
  static const Color lightSurface = Color(0xFFFCF9F6);
  static const Color lightSurface2 = Color(0xFFEFE9E3);
  static const Color lightSurface3 = Color(0xFFE6DED6);
  static const Color lightSurfaceElevated = Color(0xFFFCF9F6);
  static const Color lightClayBase = Color(0xFFFCF9F6);
  static const Color lightText = Color(0xFF2A1F17);
  static const Color lightTextSecondary = Color(0xFF62523F);
  static const Color lightTextMuted = Color(0xFF8A7A6B);
  static const Color lightShadowTint = Color(0xFF96785F);

  // 60% / 30% Dark Mode — Identik dengan website haikaldev.my.id (Liquid Glass Obsidian)
  static const Color darkBg = Color(0xFF060814);
  static const Color darkBg2 = Color(0xFF090D1A);
  static const Color darkSurface = Color(0xFF0D1222);
  static const Color darkSurface2 = Color(0xFF161C30);
  static const Color darkSurface3 = Color(0xFF1E2640);
  static const Color darkSurfaceElevated = Color(0xFF111B30);
  static const Color darkClayBase = Color(0xFF0D1222);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Brand accents for social & media
  static const Color tiktokCyan = Color(0xFF0EA5E9);
  static const Color tiktokRed = Color(0xFFFE2C55);
  static const Color instagramPink = Color(0xFFE1306C);
  static const Color youtubeRed = Color(0xFFFF0033);
  static const Color spotifyGreen = Color(0xFF1DB954);

  /// Warm Cobalt Blue gradient with a refined 2% transition into crimson-red at the corner tip.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      primaryLight,
      primary,
      primaryDeep,
      redKiss,
    ],
    stops: [0.0, 0.70, 0.975, 1.0],
  );

  /// Subtle progress/ring sweep gradient (Cobalt majority + 2% crimson warmth).
  static const List<Color> accentRingColors = [
    primaryLight,
    primary,
    primaryDeep,
    redKissSoft,
    primaryLight,
  ];

  static const List<double> accentRingStops = [
    0.0,
    0.55,
    0.94,
    0.98,
    1.0,
  ];

  static Color accentOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? primaryLight : primary;

  static Color accentInkOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? primaryInkDark : primaryInkLight;

  static Color accentSoftOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? primarySoftDark : primarySoftLight;

  static Color textOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkText : lightText;

  static Color secondaryTextOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextSecondary : lightTextSecondary;

  static Color mutedOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextMuted : lightTextMuted;

  static Color surfaceOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : lightSurface;

  static Color insetSurfaceOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface2 : lightSurface2;

  static Color subtleFillOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkSurface2.withValues(alpha: 0.78)
          : lightSurface2.withValues(alpha: 0.85);

  static Color hairlineOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.08)
          : lightTextSecondary.withValues(alpha: 0.14);
}

class AppThemeController extends ChangeNotifier {
  static const _prefKey = 'ehaikal_user_theme_dark';
  bool _isDark = false; // Default Light Mode (Warm Paper Clay)
  bool _hasUserOverride = false;

  bool get isDark => _isDark;
  bool get hasUserOverride => _hasUserOverride;

  Future<void> loadSavedPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_prefKey)) {
        _hasUserOverride = true;
        final saved = prefs.getBool(_prefKey) ?? false;
        if (_isDark != saved) {
          _isDark = saved;
          notifyListeners();
        }
      }
    } catch (_) {
      // Abaikan jika SharedPreferences belum tersedia di lingkungan uji
    }
  }

  void setDark(bool value, {bool fromUser = false}) {
    if (!fromUser && _hasUserOverride) return;
    if (fromUser) _hasUserOverride = true;
    if (_isDark != value) {
      _isDark = value;
      notifyListeners();
    }
    if (fromUser) {
      SharedPreferences.getInstance()
          .then((p) => p.setBool(_prefKey, value))
          .catchError((_) => false);
    }
  }

  void toggle() => setDark(!_isDark, fromUser: true);
}

class AppThemeScope extends InheritedNotifier<AppThemeController> {
  const AppThemeScope({
    super.key,
    required AppThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppThemeScope>();
    assert(scope != null, 'AppThemeScope not found in widget tree');
    return scope!.notifier!;
  }
}

abstract final class AppTypography {
  static TextStyle heading(
    BuildContext context, {
    double size = 21,
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? AppColors.darkText : AppColors.lightText;
    return GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color ?? defaultColor,
      height: 1.2,
      letterSpacing: -0.3,
    );
  }

  static TextStyle body(
    BuildContext context, {
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? AppColors.darkText : AppColors.lightText;
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color ?? defaultColor,
      height: height ?? 1.48,
    );
  }

  static TextStyle mono(
    BuildContext context, {
    double size = 13,
    FontWeight weight = FontWeight.w600,
    Color? color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultColor = isDark ? AppColors.darkText : AppColors.lightText;
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color ?? defaultColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final fg = isDark ? AppColors.darkText : AppColors.lightText;
    final fgSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final surface2 = isDark ? AppColors.darkSurface2 : AppColors.lightSurface2;
    final accent = isDark ? AppColors.primaryLight : AppColors.primary;
    final accentInk = isDark ? AppColors.primaryInkDark : AppColors.primaryInkLight;
    final divider = isDark
        ? AppColors.darkText.withValues(alpha: 0.12)
        : AppColors.lightTextSecondary.withValues(alpha: 0.14);

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
        primary: accent,
        onPrimary: Colors.white,
        secondary: AppColors.primaryDeep,
        onSecondary: Colors.white,
        tertiary: AppColors.redKiss,
        surface: surface,
        onSurface: fg,
        onSurfaceVariant: fgSecondary,
        surfaceContainerHighest: surface2,
      ),
      dividerColor: divider,
      iconTheme: IconThemeData(color: fg),
      primaryIconTheme: const IconThemeData(color: Colors.white),
      dividerTheme: DividerThemeData(color: divider, thickness: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
        contentTextStyle: GoogleFonts.inter(
          fontSize: 13.5,
          color: fgSecondary,
          height: 1.48,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF111B30) : AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        textStyle: GoogleFonts.inter(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: divider),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface2,
        selectedColor: isDark ? AppColors.primarySoftDark : AppColors.primarySoftLight,
        disabledColor: surface2.withValues(alpha: 0.5),
        side: BorderSide(color: divider),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
        secondaryLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: accentInk,
        ),
        checkmarkColor: accentInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accentInk),
      ),
      checkboxTheme: CheckboxThemeData(
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: fgSecondary.withValues(alpha: 0.6), width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : fgSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : (isDark ? AppColors.darkSurface3 : AppColors.lightSurface3),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF1E2430),
        contentTextStyle: GoogleFonts.inter(fontSize: 13, color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: fg,
        displayColor: fg,
      ),
    );
  }
}
