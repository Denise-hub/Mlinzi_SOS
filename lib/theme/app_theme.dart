import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand constants. These do not change with the theme.
///
/// Screens should read theme-dependent colours from [MlinziPalette]
/// (`context.palette`). The older names below are kept so code written
/// against the first palette still compiles; they describe the dark theme.
class AppColors {
  static const midnight = Color(0xFF070E24);
  static const navyDeep = Color(0xFF0A1638);
  static const navy = Color(0xFF13234F);
  static const navyMid = Color(0xFF1D3068);

  /// Dark-mode navy (#013A63), the base of the night palette.
  static const darkNavy = Color(0xFF013A63);
  static const aubergine = Color(0xFF3A1238);
  static const wine = Color(0xFF4C0D22);
  static const burgundy = Color(0xFF7A1230);
  static const alert = Color(0xFFC8193A);
  static const alertBright = Color(0xFFF0516B);
  static const success = Color(0xFF2E9E6E);
  static const warning = Color(0xFFD9922E);

  static const cream = Color(0xFFF5F6FA);
  static const surface = Color(0xFFFFFFFF);
  static const fieldFill = Color(0xFFF1F3F9);
  static const charcoal = Color(0xFF161C33);
  static const inkMuted = Color(0xFF6B7391);
  static const steel = charcoal;
  static const action = navyMid;
  static const softWhite = Color(0xFFF9FAFC);
  static const caramel = cream;
  static const warmMuted = Color(0xFFC0C7DD);
  static const softBlue = Color(0xFFA5B3D9);
  static const mutedBlue = softBlue;
  static const link = alertBright;
  static const panel = surface;
  static const sheet = navyDeep;
  static const cardShadow = Color(0x33000000);
  static const glass = Color(0x14FFFFFF);
  static const glassBorder = Color(0x1FFFFFFF);
}

/// Every colour that changes between Light and Dark mode.
///
/// `onBg*` is text and icons drawn directly on the backdrop. `surface`/`ink*`
/// are cards and what sits inside them. `brand` is the navy accent used for
/// icons and outlines; `accent` is the Mlinzi red; `accentText` is red that
/// stays readable as text on the current surface.
@immutable
class MlinziPalette extends ThemeExtension<MlinziPalette> {
  const MlinziPalette({
    required this.brightness,
    required this.bgTop,
    required this.bgMid,
    required this.bgLow,
    required this.bgBottom,
    required this.blobBlue,
    required this.blobRed,
    required this.blobPlum,
    required this.blobStrength,
    required this.onBg,
    required this.onBgMuted,
    required this.onBgSoft,
    required this.glass,
    required this.glassBorder,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceBorder,
    required this.ink,
    required this.inkMuted,
    required this.field,
    required this.fieldBorder,
    required this.brand,
    required this.accent,
    required this.accentText,
    required this.success,
    required this.warning,
    required this.navBar,
    required this.shadow,
    required this.scrim,
  });

  final Brightness brightness;
  final Color bgTop;
  final Color bgMid;
  final Color bgLow;
  final Color bgBottom;
  final Color blobBlue;
  final Color blobRed;
  final Color blobPlum;
  final double blobStrength;
  final Color onBg;
  final Color onBgMuted;
  final Color onBgSoft;
  final Color glass;
  final Color glassBorder;
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceBorder;
  final Color ink;
  final Color inkMuted;
  final Color field;
  final Color fieldBorder;
  final Color brand;
  final Color accent;
  final Color accentText;
  final Color success;
  final Color warning;
  final Color navBar;
  final Color shadow;
  final Color scrim;

  bool get isDark => brightness == Brightness.dark;

  /// Night palette built on navy #013A63 (exact for the background), with
  /// lighter/darker tints of the same blue for cards, fields and depth.
  static const dark = MlinziPalette(
    brightness: Brightness.dark,
    bgTop: Color(0xFF013A63),
    bgMid: Color(0xFF01345A),
    bgLow: Color(0xFF012D4F),
    bgBottom: Color(0xFF14203D),
    blobBlue: Color(0xFF0B5C94),
    blobRed: Color(0xFF7E1532),
    blobPlum: Color(0xFF2E1745),
    blobStrength: 0.7,
    onBg: Color(0xFFEEF1F8),
    onBgMuted: Color(0xFFA3BCD3),
    onBgSoft: Color(0xFFC4CADD),
    glass: Color(0x12FFFFFF),
    glassBorder: Color(0x1CFFFFFF),
    surface: Color(0xFF03497A),
    surfaceAlt: Color(0xFF045285),
    surfaceBorder: Color(0x1FFFFFFF),
    ink: Color(0xFFEEF1F8),
    inkMuted: Color(0xFF9DB6CC),
    field: Color(0xFF055A8F),
    fieldBorder: Color(0x24FFFFFF),
    brand: Color(0xFF8CC4EC),
    accent: Color(0xFFD72445),
    accentText: Color(0xFFF26A80),
    success: Color(0xFF4CC28E),
    warning: Color(0xFFF0B45E),
    navBar: Color(0xE6013A63),
    shadow: Color(0x66001426),
    scrim: Color(0x99001426),
  );

  /// Daylight palette: porcelain white with soft navy and blush light.
  static const light = MlinziPalette(
    brightness: Brightness.light,
    bgTop: Color(0xFFF3F5FB),
    bgMid: Color(0xFFF1F3FA),
    bgLow: Color(0xFFF4F0F6),
    bgBottom: Color(0xFFF7EEF1),
    blobBlue: Color(0xFFB9C7EE),
    blobRed: Color(0xFFF1BFCB),
    blobPlum: Color(0xFFDCD3EE),
    blobStrength: 0.55,
    onBg: Color(0xFF111A3A),
    onBgMuted: Color(0xFF586285),
    onBgSoft: Color(0xFF4B5578),
    glass: Color(0xB3FFFFFF),
    glassBorder: Color(0x1A13234F),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF7F8FC),
    surfaceBorder: Color(0x1413234F),
    ink: Color(0xFF141A33),
    inkMuted: Color(0xFF656E8E),
    field: Color(0xFFF1F3F9),
    fieldBorder: Color(0x1A13234F),
    brand: Color(0xFF1D3068),
    accent: Color(0xFFC8193A),
    accentText: Color(0xFFB8173A),
    success: Color(0xFF23855B),
    warning: Color(0xFFB8741A),
    navBar: Color(0xE6FFFFFF),
    shadow: Color(0x2613234F),
    scrim: Color(0x66111A3A),
  );

  @override
  MlinziPalette copyWith() => this;

  @override
  MlinziPalette lerp(ThemeExtension<MlinziPalette>? other, double t) {
    if (other is! MlinziPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return MlinziPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      bgTop: c(bgTop, other.bgTop),
      bgMid: c(bgMid, other.bgMid),
      bgLow: c(bgLow, other.bgLow),
      bgBottom: c(bgBottom, other.bgBottom),
      blobBlue: c(blobBlue, other.blobBlue),
      blobRed: c(blobRed, other.blobRed),
      blobPlum: c(blobPlum, other.blobPlum),
      blobStrength: blobStrength + (other.blobStrength - blobStrength) * t,
      onBg: c(onBg, other.onBg),
      onBgMuted: c(onBgMuted, other.onBgMuted),
      onBgSoft: c(onBgSoft, other.onBgSoft),
      glass: c(glass, other.glass),
      glassBorder: c(glassBorder, other.glassBorder),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      surfaceBorder: c(surfaceBorder, other.surfaceBorder),
      ink: c(ink, other.ink),
      inkMuted: c(inkMuted, other.inkMuted),
      field: c(field, other.field),
      fieldBorder: c(fieldBorder, other.fieldBorder),
      brand: c(brand, other.brand),
      accent: c(accent, other.accent),
      accentText: c(accentText, other.accentText),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      navBar: c(navBar, other.navBar),
      shadow: c(shadow, other.shadow),
      scrim: c(scrim, other.scrim),
    );
  }
}

extension MlinziPaletteX on BuildContext {
  /// Theme-aware colours. Reading this makes the widget rebuild on a theme switch.
  MlinziPalette get palette =>
      Theme.of(this).extension<MlinziPalette>() ?? MlinziPalette.dark;
}

class AppDecor {
  /// Primary action: deep red blending into navy, as in the design reference.
  static const buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFC81D3D), Color(0xFF7A1536), Color(0xFF26214F)],
  );

  static const urgentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE02A4B), Color(0xFFA3132F)],
  );

  /// Hero cards (active journey, alert status). Readable with white text in both themes.
  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFAF1B3B), Color(0xFF5B1843), Color(0xFF1E2558)],
  );

  /// Dark-mode versions: the red blends into the night navy #013A63.
  static const buttonGradientDark = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFC81D3D), Color(0xFF7A1536), Color(0xFF013A63)],
  );

  static const headerGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFAF1B3B), Color(0xFF4A1D4E), Color(0xFF013A63)],
  );

  static LinearGradient buttonFor(MlinziPalette p) => p.isDark ? buttonGradientDark : buttonGradient;
  static LinearGradient headerFor(MlinziPalette p) => p.isDark ? headerGradientDark : headerGradient;

  static const safeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E9E6E), Color(0xFF1F6F59)],
  );

  static List<BoxShadow> shadowFor(MlinziPalette p) => [
        BoxShadow(
          color: p.shadow,
          blurRadius: p.isDark ? 28 : 22,
          spreadRadius: -6,
          offset: const Offset(0, 12),
        ),
      ];

  /// Dark-theme shadow; prefer [shadowFor].
  static List<BoxShadow> get softShadow => shadowFor(MlinziPalette.dark);

  static List<BoxShadow> glow(Color color, {double alpha = 0.4, double blur = 20}) => [
        BoxShadow(
          color: color.withValues(alpha: alpha),
          blurRadius: blur,
          spreadRadius: -5,
          offset: const Offset(0, 8),
        ),
      ];

  static BoxDecoration glassCard(MlinziPalette p, {double radius = AppSpace.radiusLg}) =>
      BoxDecoration(
        color: p.glass,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.glassBorder),
      );
}

class AppSpace {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const radius = 16.0;
  static const radiusLg = 24.0;
  static const pill = 999.0;
  static const icon = 22.0;
  static const tap = 48.0;
  static const page = 20.0;
}

class AppTheme {
  static const font = 'Poppins';

  static ThemeData get dark => _build(MlinziPalette.dark);
  static ThemeData get light => _build(MlinziPalette.light);

  static ThemeData _build(MlinziPalette p) {
    final dark = p.isDark;
    final scheme = (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: p.accent,
      onPrimary: Colors.white,
      secondary: p.brand,
      onSecondary: dark ? AppColors.darkNavy : Colors.white,
      surface: p.surface,
      onSurface: p.ink,
      error: p.accentText,
      onError: Colors.white,
      outline: p.fieldBorder,
    );

    TextStyle s(double size, FontWeight w, Color c, {double? h, double? ls}) => TextStyle(
          fontFamily: font,
          fontSize: size,
          fontWeight: w,
          color: c,
          height: h,
          letterSpacing: ls,
        );

    final textTheme = TextTheme(
      headlineLarge: s(27, FontWeight.w700, p.onBg, h: 1.2, ls: -0.2),
      headlineMedium: s(22, FontWeight.w700, p.onBg, h: 1.25),
      titleLarge: s(18, FontWeight.w600, p.onBg),
      titleMedium: s(16, FontWeight.w600, p.onBg),
      bodyLarge: s(16, FontWeight.w400, p.onBg, h: 1.45),
      bodyMedium: s(15, FontWeight.w400, p.onBg, h: 1.45),
      bodySmall: s(13, FontWeight.w400, p.onBgSoft, h: 1.4),
      labelLarge: s(14, FontWeight.w600, p.onBg),
      labelSmall: s(11, FontWeight.w600, p.onBgMuted, ls: 1.2),
    );

    final cardRadius = BorderRadius.circular(AppSpace.radiusLg);

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.bgTop,
      canvasColor: p.surface,
      highlightColor: Colors.transparent,
      focusColor: p.brand.withValues(alpha: 0.14),
      fontFamily: font,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerColor: p.surfaceBorder,
      iconTheme: IconThemeData(color: p.onBg),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.onBg,
        // A transparent bar makes Flutter guess a dark background; say it plainly.
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        ),
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: s(18, FontWeight.w600, p.onBg),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      listTileTheme: ListTileThemeData(
        textColor: p.ink,
        iconColor: p.brand,
        titleTextStyle: s(15, FontWeight.w600, p.ink),
        subtitleTextStyle: s(13, FontWeight.w400, p.inkMuted),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.surfaceBorder),
        ),
        titleTextStyle: s(20, FontWeight.w700, p.ink),
        contentTextStyle: s(15, FontWeight.w400, p.inkMuted, h: 1.4),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.inkMuted,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF024A7D) : const Color(0xFF13234F),
        contentTextStyle: s(14, FontWeight.w500, Colors.white),
        actionTextColor: const Color(0xFFFF9BAB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accentText,
          textStyle: s(14, FontWeight.w600, p.accentText),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: s(16, FontWeight.w700, Colors.white),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? p.accent : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? Colors.white : p.ink,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: p.fieldBorder)),
          textStyle: WidgetStatePropertyAll(s(13, FontWeight.w600, p.ink)),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : Colors.transparent,
        ),
        side: BorderSide(color: p.inkMuted, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : p.inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accent : p.field,
        ),
        trackOutlineColor: WidgetStatePropertyAll(p.fieldBorder),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.field,
        labelStyle: s(14, FontWeight.w500, p.inkMuted),
        hintStyle: s(14, FontWeight.w400, p.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpace.radius),
          borderSide: BorderSide.none,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: s(14, FontWeight.w500, p.ink),
      ),
    );
  }
}
