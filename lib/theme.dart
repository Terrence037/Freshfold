import 'package:material_ui/material_ui.dart';

/// FreshFold brand colors (light theme). All text/background pairs below meet
/// WCAG AA contrast (4.5:1 for body text).
class FreshFoldColors {
  static const Color primary = Color(0xFF00798C);
  static const Color primaryDark = Color(0xFF004E5C);
  static const Color secondary = Color(0xFF1AA7BD);

  /// Bright aqua used only for decoration (gradients, illustrations).
  static const Color aqua = Color(0xFF3CD3E4);

  static const Color background = Color(0xFFF1F9FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color mintSurface = Color(0xFFEAF6F8);
  static const Color mintSoft = Color(0xFFDDF0F4);
  static const Color mintContainer = Color(0xFFCDEAF0);
  static const Color mintMuted = Color(0xFF9CCBD6);

  static const Color textPrimary = Color(0xFF0B2A33);
  static const Color textSecondary = Color(0xFF45666F);
  static const Color border = Color(0xFFCFE3E8);

  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFB45309);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF0369A1);
  static const Color star = Color(0xFFF59E0B);
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.mintSurface,
    required this.mintSoft,
    required this.mintContainer,
    required this.mintMuted,
    required this.success,
    required this.warning,
    required this.info,
    required this.star,
    required this.heroStart,
    required this.heroEnd,
  });

  final Color mintSurface;
  final Color mintSoft;
  final Color mintContainer;
  final Color mintMuted;
  final Color success;
  final Color warning;
  final Color info;
  final Color star;

  /// Gradient used behind headers and hero cards.
  final Color heroStart;
  final Color heroEnd;

  LinearGradient get heroGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroStart, heroEnd],
  );

  static const AppColors light = AppColors(
    mintSurface: FreshFoldColors.mintSurface,
    mintSoft: FreshFoldColors.mintSoft,
    mintContainer: FreshFoldColors.mintContainer,
    mintMuted: FreshFoldColors.mintMuted,
    success: FreshFoldColors.success,
    warning: FreshFoldColors.warning,
    info: FreshFoldColors.info,
    star: FreshFoldColors.star,
    heroStart: Color(0xFF00798C),
    heroEnd: Color(0xFF1AA7BD),
  );

  static const AppColors dark = AppColors(
    mintSurface: Color(0xFF12262C),
    mintSoft: Color(0xFF173039),
    mintContainer: Color(0xFF1E3E49),
    mintMuted: Color(0xFF3A6B7A),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    info: Color(0xFF38BDF8),
    star: Color(0xFFFBBF24),
    heroStart: Color(0xFF0B5E6E),
    heroEnd: Color(0xFF127C90),
  );

  @override
  AppColors copyWith({
    Color? mintSurface,
    Color? mintSoft,
    Color? mintContainer,
    Color? mintMuted,
    Color? success,
    Color? warning,
    Color? info,
    Color? star,
    Color? heroStart,
    Color? heroEnd,
  }) {
    return AppColors(
      mintSurface: mintSurface ?? this.mintSurface,
      mintSoft: mintSoft ?? this.mintSoft,
      mintContainer: mintContainer ?? this.mintContainer,
      mintMuted: mintMuted ?? this.mintMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      star: star ?? this.star,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      mintSurface: Color.lerp(mintSurface, other.mintSurface, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      mintContainer: Color.lerp(mintContainer, other.mintContainer, t)!,
      mintMuted: Color.lerp(mintMuted, other.mintMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      star: Color.lerp(star, other.star, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
    );
  }
}

extension ThemeAppColors on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

ThemeData buildTheme() => _build(Brightness.light);

ThemeData buildDarkTheme() => _build(Brightness.dark);

ThemeData _build(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final extra = dark ? AppColors.dark : AppColors.light;

  final base = ColorScheme.fromSeed(
    seedColor: FreshFoldColors.primary,
    brightness: brightness,
  );

  final scheme = dark
      ? base.copyWith(
          primary: const Color(0xFF5CD6EA),
          onPrimary: const Color(0xFF00252C),
          primaryContainer: const Color(0xFF0E4D5B),
          onPrimaryContainer: const Color(0xFFCFF4FB),
          secondary: const Color(0xFF7FDDEB),
          onSecondary: const Color(0xFF00252C),
          secondaryContainer: const Color(0xFF173039),
          onSecondaryContainer: const Color(0xFFDDF0F4),
          tertiary: const Color(0xFF9BE3EF),
          surface: const Color(0xFF0E1E23),
          onSurface: const Color(0xFFE3F1F4),
          onSurfaceVariant: const Color(0xFFA6C2CA),
          surfaceContainerHighest: const Color(0xFF173039),
          outline: const Color(0xFF2E4B55),
          outlineVariant: const Color(0xFF2E4B55),
          error: const Color(0xFFFF8A80),
          onError: const Color(0xFF3B0A06),
        )
      : base.copyWith(
          primary: FreshFoldColors.primary,
          onPrimary: Colors.white,
          primaryContainer: FreshFoldColors.mintContainer,
          onPrimaryContainer: FreshFoldColors.primaryDark,
          secondary: FreshFoldColors.secondary,
          onSecondary: Colors.white,
          secondaryContainer: FreshFoldColors.mintSoft,
          onSecondaryContainer: FreshFoldColors.textPrimary,
          tertiary: FreshFoldColors.primaryDark,
          surface: FreshFoldColors.surface,
          onSurface: FreshFoldColors.textPrimary,
          onSurfaceVariant: FreshFoldColors.textSecondary,
          surfaceContainerHighest: FreshFoldColors.mintSurface,
          outline: FreshFoldColors.border,
          outlineVariant: FreshFoldColors.border,
          error: FreshFoldColors.error,
          onError: Colors.white,
        );

  final pageBackground = dark
      ? const Color(0xFF0A1619)
      : FreshFoldColors.background;
  final radius = BorderRadius.circular(14);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: pageBackground,
    extensions: [extra],
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: pageBackground,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outline),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 24,
          color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.primary.withAlpha(110)),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surface,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: scheme.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: TextStyle(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? scheme.primaryContainer
              : scheme.surface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant;
        }),
        side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.onSurfaceVariant;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerHighest;
      }),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primaryContainer,
    ),
    dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFE3F1F4) : scheme.onSurface,
      contentTextStyle: TextStyle(
        color: dark ? const Color(0xFF0B2A33) : scheme.surface,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
  );
}
