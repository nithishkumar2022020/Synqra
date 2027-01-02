import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic design token extension for SYNQRA Scholar.
/// Strictly cohesive two-tone architectural palette (zero out-of-theme blue):
/// - Obsidian Dark: #060A12 canvas, #10B981 emerald provenance, crisp Warm
///   Alabaster (#F1F5F9 -> #E2E8F0) primary action buttons with #060A12 ink.
/// - Archival Vellum Light: #F7F7F4 paper, #0F5132 forest provenance, deep
///   Obsidian Ink (#1E242B -> #111827) primary action buttons with #F7F7F4 text.
@immutable
class ScholarPalette extends ThemeExtension<ScholarPalette> {
  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color ink;
  final Color inkSecondary;
  final Color border;
  final Color borderStrong;
  final Color primary;
  final Color primarySoft;
  final Color ctaTop;
  final Color ctaBottom;
  final Color ctaBorder;
  final Color onPrimary;
  final Color provenance;
  final Color provenanceSoft;
  final Color supported;
  final Color supportedSoft;
  final Color partial;
  final Color partialSoft;
  final Color contradicted;
  final Color contradictedSoft;

  const ScholarPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.ink,
    required this.inkSecondary,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.primarySoft,
    required this.ctaTop,
    required this.ctaBottom,
    required this.ctaBorder,
    required this.onPrimary,
    required this.provenance,
    required this.provenanceSoft,
    required this.supported,
    required this.supportedSoft,
    required this.partial,
    required this.partialSoft,
    required this.contradicted,
    required this.contradictedSoft,
  });

  LinearGradient get ctaGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[ctaTop, ctaBottom],
  );

  /// Light Mode — Archival Vellum (Deep Charcoal-Ink CTAs + Forest Provenance)
  static const ScholarPalette light = ScholarPalette(
    canvas: Color(0xFFF7F7F4),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEFEFE9),
    ink: Color(0xFF111827),
    inkSecondary: Color(0xFF4B5563),
    border: Color(0xFFDCDCD4),
    borderStrong: Color(0xFF848B94),
    primary: Color(0xFF0F5132),
    primarySoft: Color(0xFFEBF4EE),
    ctaTop: Color(0xFF1F262E),
    ctaBottom: Color(0xFF11161C),
    ctaBorder: Color(0xFF0B0F14),
    onPrimary: Color(0xFFF7F7F4),
    provenance: Color(0xFF0F766E),
    provenanceSoft: Color(0xFFE6F4F2),
    supported: Color(0xFF0F5132),
    supportedSoft: Color(0xFFEBF4EE),
    partial: Color(0xFFA14807),
    partialSoft: Color(0xFFFEF3C7),
    contradicted: Color(0xFFBE123C),
    contradictedSoft: Color(0xFFFFE4E6),
  );

  /// Dark Mode — Obsidian & Emerald (Crisp Alabaster CTAs + Emerald Provenance)
  static const ScholarPalette dark = ScholarPalette(
    canvas: Color(0xFF060A12),
    surface: Color(0xFF0B111E),
    surfaceSubtle: Color(0xFF10192B),
    ink: Color(0xFFF1F5F9),
    inkSecondary: Color(0xFF94A3B8),
    border: Color(0xFF1C2940),
    borderStrong: Color(0xFF586C8C),
    primary: Color(0xFF10B981),
    primarySoft: Color(0xFF0D2624),
    ctaTop: Color(0xFFF8FAFC),
    ctaBottom: Color(0xFFE2E8F0),
    ctaBorder: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF060A12),
    provenance: Color(0xFF2DD4BF),
    provenanceSoft: Color(0xFF0D252B),
    supported: Color(0xFF10B981),
    supportedSoft: Color(0xFF0D2624),
    partial: Color(0xFFF59E0B),
    partialSoft: Color(0xFF2E2008),
    contradicted: Color(0xFFF43F5E),
    contradictedSoft: Color(0xFF32111B),
  );

  static ScholarPalette of(BuildContext context) {
    return Theme.of(context).extension<ScholarPalette>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  ScholarPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? ink,
    Color? inkSecondary,
    Color? border,
    Color? borderStrong,
    Color? primary,
    Color? primarySoft,
    Color? ctaTop,
    Color? ctaBottom,
    Color? ctaBorder,
    Color? onPrimary,
    Color? provenance,
    Color? provenanceSoft,
    Color? supported,
    Color? supportedSoft,
    Color? partial,
    Color? partialSoft,
    Color? contradicted,
    Color? contradictedSoft,
  }) {
    return ScholarPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      ctaTop: ctaTop ?? this.ctaTop,
      ctaBottom: ctaBottom ?? this.ctaBottom,
      ctaBorder: ctaBorder ?? this.ctaBorder,
      onPrimary: onPrimary ?? this.onPrimary,
      provenance: provenance ?? this.provenance,
      provenanceSoft: provenanceSoft ?? this.provenanceSoft,
      supported: supported ?? this.supported,
      supportedSoft: supportedSoft ?? this.supportedSoft,
      partial: partial ?? this.partial,
      partialSoft: partialSoft ?? this.partialSoft,
      contradicted: contradicted ?? this.contradicted,
      contradictedSoft: contradictedSoft ?? this.contradictedSoft,
    );
  }

  @override
  ScholarPalette lerp(ThemeExtension<ScholarPalette>? other, double t) {
    if (other is! ScholarPalette) return this;
    return ScholarPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      ctaTop: Color.lerp(ctaTop, other.ctaTop, t)!,
      ctaBottom: Color.lerp(ctaBottom, other.ctaBottom, t)!,
      ctaBorder: Color.lerp(ctaBorder, other.ctaBorder, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      provenance: Color.lerp(provenance, other.provenance, t)!,
      provenanceSoft: Color.lerp(provenanceSoft, other.provenanceSoft, t)!,
      supported: Color.lerp(supported, other.supported, t)!,
      supportedSoft: Color.lerp(supportedSoft, other.supportedSoft, t)!,
      partial: Color.lerp(partial, other.partial, t)!,
      partialSoft: Color.lerp(partialSoft, other.partialSoft, t)!,
      contradicted: Color.lerp(contradicted, other.contradicted, t)!,
      contradictedSoft:
          Color.lerp(contradictedSoft, other.contradictedSoft, t)!,
    );
  }
}

class ScholarTypography {
  static const List<String> _serifFallbacks = <String>[
    'Iowan Old Style',
    'Palatino',
    'Noto Serif',
    'Georgia',
    'serif',
  ];

  static const List<String> _monoFallbacks = <String>[
    'SF Mono',
    'Menlo',
    'monospace',
  ];

  // Cache resolved GoogleFonts family names per weight to avoid repeated font
  // registry lookups on every frame/widget build during 120Hz scrolling.
  static final Map<FontWeight, String?> _newsreaderFamilyCache = {};
  static final Map<FontWeight, String?> _jetBrainsMonoFamilyCache = {};

  static String? _resolveNewsreaderFamily(FontWeight weight) {
    if (!GoogleFonts.config.allowRuntimeFetching) return null;
    if (_newsreaderFamilyCache.containsKey(weight)) {
      return _newsreaderFamilyCache[weight];
    }
    try {
      final family = GoogleFonts.newsreader(fontWeight: weight).fontFamily;
      _newsreaderFamilyCache[weight] = family;
      return family;
    } catch (_) {
      _newsreaderFamilyCache[weight] = null;
      return null;
    }
  }

  static String? _resolveJetBrainsMonoFamily(FontWeight weight) {
    if (!GoogleFonts.config.allowRuntimeFetching) return null;
    if (_jetBrainsMonoFamilyCache.containsKey(weight)) {
      return _jetBrainsMonoFamilyCache[weight];
    }
    try {
      final family = GoogleFonts.jetBrainsMono(fontWeight: weight).fontFamily;
      _jetBrainsMonoFamilyCache[weight] = family;
      return family;
    } catch (_) {
      _jetBrainsMonoFamilyCache[weight] = null;
      return null;
    }
  }

  /// Editorial 400-weight serif display — zero heavy AI bold bloat.
  static TextStyle display({
    required Color color,
    double fontSize = 21,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.18,
    double letterSpacing = -0.35,
  }) {
    final family = _resolveNewsreaderFamily(FontWeight.w400);
    return TextStyle(
      fontFamily: family ?? 'Iowan Old Style',
      fontFamilyFallback: _serifFallbacks,
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle manuscript({
    required Color color,
    double fontSize = 15.5,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.56,
  }) {
    final family = _resolveNewsreaderFamily(fontWeight);
    return TextStyle(
      fontFamily: family ?? 'Iowan Old Style',
      fontFamilyFallback: _serifFallbacks,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
    );
  }

  static TextStyle sans({
    required Color color,
    double fontSize = 13.5,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.38,
    double? letterSpacing = -0.08,
  }) {
    return TextStyle(
      fontFamily: 'Helvetica Neue',
      fontFamilyFallback: const ['-apple-system', 'Segoe UI', 'sans-serif'],
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle mono({
    required Color color,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    double height = 1.32,
  }) {
    final family = _resolveJetBrainsMonoFamily(fontWeight);
    return TextStyle(
      fontFamily: family ?? 'SF Mono',
      fontFamilyFallback: _monoFallbacks,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

/// Theme-Native Monochromatic Action Button (Alabaster on Obsidian / Ink on Vellum, 4px corners).
class ScholarActionButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Widget? leading;
  final bool expand;
  final EdgeInsetsGeometry padding;

  const ScholarActionButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.leading,
    this.expand = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
  });

  @override
  State<ScholarActionButton> createState() => _ScholarActionButtonState();
}

class _ScholarActionButtonState extends State<ScholarActionButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final p = ScholarPalette.of(context);
    final enabled = widget.onPressed != null;
    final radius = BorderRadius.circular(ScholarTheme.radiusMd);

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.leading != null) ...[
          widget.leading!,
          const SizedBox(width: 8),
        ] else if (widget.icon != null) ...[
          ExcludeSemantics(
            child: Icon(
              widget.icon,
              size: 16,
              color: enabled ? p.onPrimary : p.inkSecondary,
            ),
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ScholarTypography.sans(
              color: enabled ? p.onPrimary : p.inkSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.expand ? double.infinity : 48,
          minHeight: 48,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: enabled ? p.ctaGradient : null,
            color: enabled ? null : p.surfaceSubtle,
            border: Border.all(
              color:
                  !enabled ? p.border : (_isFocused ? p.primary : p.ctaBorder),
              width: _isFocused && enabled ? 2 : 1,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              focusColor: p.primary.withValues(alpha: 0.28),
              onFocusChange: (focused) {
                if (_isFocused != focused) {
                  setState(() => _isFocused = focused);
                }
              },
              onTap: widget.onPressed,
              child: Padding(padding: widget.padding, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class ScholarTheme {
  /// Crisp architectural radii (zero rounded squircles).
  static const double radiusSm = 3.0;
  static const double radiusMd = 4.0;
  static const double radiusLg = 6.0;

  static Duration motionFast(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 130);

  static Duration motionStandard(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200);

  static ThemeData? _cachedLight;
  static ThemeData? _cachedDark;
  static bool? _cachedRuntimeFetching;

  static ThemeData build({required bool isDark}) {
    final allowFetch = GoogleFonts.config.allowRuntimeFetching;
    if (_cachedRuntimeFetching != allowFetch) {
      _cachedLight = null;
      _cachedDark = null;
      _cachedRuntimeFetching = allowFetch;
    }
    final cached = isDark ? _cachedDark : _cachedLight;
    if (cached != null) return cached;

    final p = isDark ? ScholarPalette.dark : ScholarPalette.light;
    final scheme = ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primarySoft,
      onPrimaryContainer: p.ink,
      secondary: p.provenance,
      onSecondary: isDark ? const Color(0xFF060A12) : Colors.white,
      secondaryContainer: p.provenanceSoft,
      onSecondaryContainer: p.ink,
      error: p.contradicted,
      onError: isDark ? const Color(0xFF060A12) : Colors.white,
      surface: p.surface,
      onSurface: p.ink,
      outline: p.border,
      outlineVariant: p.border.withValues(alpha: 0.65),
    );

    final built = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.surface,
      dividerColor: p.border,
      focusColor: p.primary.withValues(alpha: 0.28),
      hoverColor: p.ink.withValues(alpha: 0.04),
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: ScholarTypography.display(color: p.ink, fontSize: 18),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        hintStyle: ScholarTypography.sans(
          color: p.inkSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: ScholarTypography.sans(
          color: p.inkSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.borderStrong, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.contradicted, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: p.contradicted, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.ctaBottom,
          foregroundColor: p.onPrimary,
          elevation: 0,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: ScholarTypography.sans(
            color: p.onPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ).copyWith(
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return BorderSide(color: p.primary, width: 2);
            }
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: p.border, width: 1);
            }
            return BorderSide(color: p.ctaBorder, width: 1);
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: ScholarTypography.sans(
            color: p.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ).copyWith(
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return BorderSide(color: p.primary, width: 2);
            }
            return BorderSide(color: p.borderStrong, width: 1);
          }),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.primarySoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        selectedIconTheme: IconThemeData(color: p.primary, size: 20),
        unselectedIconTheme: IconThemeData(color: p.inkSecondary, size: 20),
        selectedLabelTextStyle: ScholarTypography.sans(
          color: p.ink,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: ScholarTypography.sans(
          color: p.inkSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.72 : 0.45),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: p.borderStrong, width: 1),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(radiusLg),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.surfaceSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: p.borderStrong),
        ),
        contentTextStyle: ScholarTypography.sans(
          color: p.ink,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (isDark) {
      _cachedDark = built;
    } else {
      _cachedLight = built;
    }
    return built;
  }
}
