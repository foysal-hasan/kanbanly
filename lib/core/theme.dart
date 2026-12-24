import 'package:material_ui/material_ui.dart';

/// 4-point spacing scale.
abstract final class Gap {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Font families bundled with the app.
enum BrandFont {
  plusJakartaSans('PlusJakartaSans');

  const BrandFont(this.family);

  final String family;
}

/// Visual identity of the app.
class Brand {
  const Brand({
    required this.color,
    this.accent,
    this.font = BrandFont.plusJakartaSans,
    this.bodyFont,
    this.radius = 16,
    this.lightBackground,
    this.darkBackground,
    this.defaultMode = ThemeMode.light,
  });

  final Color color;

  /// Mapped to `colorScheme.tertiary`.
  final Color? accent;
  final BrandFont font;

  /// Body text family. Defaults to [font].
  final BrandFont? bodyFont;
  final double radius;
  final Color? lightBackground;
  final Color? darkBackground;
  final ThemeMode defaultMode;

  ThemeData theme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final generated = ColorScheme.fromSeed(
      seedColor: color,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final primary = isLight ? color : _readableOnDark(color);
    final background = isLight
        ? lightBackground ?? Color.lerp(Colors.white, color, 0.025)!
        : darkBackground ?? Color.lerp(const Color(0xFF0E0F12), color, 0.04)!;
    final card = isLight
        ? Colors.white
        : Color.alphaBlend(Colors.white.withValues(alpha: 0.06), background);
    final scheme = generated.copyWith(
      primary: primary,
      onPrimary: _onColor(primary),
      tertiary: accent,
      onTertiary: accent == null ? null : _onColor(accent!),
      surface: background,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      outlineVariant: isLight
          ? Color.lerp(const Color(0xFFE6E7EB), color, 0.06)
          : Colors.white.withValues(alpha: 0.10),
    );
    final body = bodyFont ?? font;
    final base = ThemeData(
      colorScheme: scheme,
      fontFamily: body.family,
      scaffoldBackgroundColor: background,
    );
    TextStyle? display(TextStyle? s, FontWeight w, double spacing) =>
        s?.copyWith(
          fontFamily: font.family,
          fontWeight: w,
          letterSpacing: spacing,
          color: scheme.onSurface,
        );
    // ThemeData leaves sizes unset until localization; component themes below
    // need them now.
    final t = Typography.material2021().englishLike.merge(base.textTheme);
    final text = t.copyWith(
      displayLarge: display(t.displayLarge, FontWeight.w700, -1.5),
      displayMedium: display(t.displayMedium, FontWeight.w700, -1.2),
      displaySmall: display(t.displaySmall, FontWeight.w700, -0.8),
      headlineLarge: display(t.headlineLarge, FontWeight.w700, -0.6),
      headlineMedium: display(t.headlineMedium, FontWeight.w700, -0.5),
      headlineSmall: display(t.headlineSmall, FontWeight.w700, -0.4),
      titleLarge: display(t.titleLarge, FontWeight.w700, -0.3),
      titleMedium: t.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
      ),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 0.75),
    );
    OutlineInputBorder border(Color c, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius * 0.75),
          borderSide: BorderSide(color: c, width: width),
        );
    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: shape.copyWith(side: BorderSide(color: scheme.outlineVariant)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: controlShape,
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: controlShape,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        // A red focus ring would read as an error.
        focusedBorder: border(
          _isRed(primary) ? scheme.onSurface : primary,
          1.5,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: primary,
        checkmarkColor: scheme.onPrimary,
        showCheckmark: false,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        labelStyle: text.labelLarge,
        secondaryLabelStyle: text.labelLarge?.copyWith(color: scheme.onPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        height: 68,
        indicatorColor: primary.withValues(alpha: 0.14),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: primary,
          selectedForegroundColor: scheme.onPrimary,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: controlShape,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      listTileTheme: ListTileThemeData(shape: controlShape),
    );
  }

  static bool _isRed(Color c) {
    final hsl = HSLColor.fromColor(c);
    return hsl.saturation > 0.5 && (hsl.hue < 14 || hsl.hue > 344);
  }

  static Color _onColor(Color c) =>
      c.computeLuminance() > 0.36 ? const Color(0xFF14151A) : Colors.white;

  static Color _readableOnDark(Color c) {
    final hsl = HSLColor.fromColor(c);
    return hsl.lightness >= 0.62 ? c : hsl.withLightness(0.66).toColor();
  }
}

extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}
