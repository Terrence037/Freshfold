import 'package:material_ui/material_ui.dart';

/// FreshFold brand & system color tokens.
class FreshFoldColors {
  static const Color primary = Color(0xFF00796B);
  static const Color primaryDark = Color(0xFF004D40);
  static const Color secondary = Color(0xFF26A69A);

  static const Color background = Color(0xFFF7FAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color mintSurface = Color(0xFFF1F7F6);
  static const Color mintSoft = Color(0xFFE8F3F1);
  static const Color mintContainer = Color(0xFFE0ECEA);
  static const Color mintMuted = Color(0xFFB7D3CF);

  static const Color textPrimary = Color(0xFF102A27);
  static const Color textSecondary = Color(0xFF4A615E);
  static const Color border = Color(0xFFD5E2E0);

  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF0277BD);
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
  });

  final Color mintSurface;
  final Color mintSoft;
  final Color mintContainer;
  final Color mintMuted;
  final Color success;
  final Color warning;
  final Color info;
  final Color star;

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
    );
  }
}

extension ThemeAppColors on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ??
      const AppColors(
        mintSurface: FreshFoldColors.mintSurface,
        mintSoft: FreshFoldColors.mintSoft,
        mintContainer: FreshFoldColors.mintContainer,
        mintMuted: FreshFoldColors.mintMuted,
        success: FreshFoldColors.success,
        warning: FreshFoldColors.warning,
        info: FreshFoldColors.info,
        star: FreshFoldColors.star,
      );
}

ThemeData buildTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: FreshFoldColors.primary,
    brightness: Brightness.light,
  );

  final scheme = base.copyWith(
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

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: FreshFoldColors.background,
    extensions: const [
      AppColors(
        mintSurface: FreshFoldColors.mintSurface,
        mintSoft: FreshFoldColors.mintSoft,
        mintContainer: FreshFoldColors.mintContainer,
        mintMuted: FreshFoldColors.mintMuted,
        success: FreshFoldColors.success,
        warning: FreshFoldColors.warning,
        info: FreshFoldColors.info,
        star: FreshFoldColors.star,
      ),
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surface,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: scheme.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primaryContainer,
    ),
    dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.onSurface,
      contentTextStyle: TextStyle(color: scheme.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.8),
      ),
    ),
  );
}