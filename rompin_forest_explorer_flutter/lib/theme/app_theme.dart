import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Color extension
// ---------------------------------------------------------------------------
extension ColorFromHex on Color {
  /// Creates a [Color] from a hex string, e.g. `'#2E7D32'` or `'2E7D32'`.
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('FF');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }
}

// ---------------------------------------------------------------------------
// AppTheme – ASD-friendly colour palette & design tokens
// ---------------------------------------------------------------------------
class AppTheme {
  AppTheme._();

  // ── Primary palette ──────────────────────────────────────────────────────
  static const Color forestGreen = Color(0xFF1F6F4A);
  static const Color emerald = Color(0xFF2B7A55);
  static const Color softBlue = Color(0xFF3B82B8);
  static const Color warmBeige = Color(0xFFF6EAD2);
  static const Color lightGreen = Color(0xFFB9E3CC);
  static const Color softOrange = Color(0xFFC26A1B);
  static const Color darkGreen = Color(0xFF0F4630);
  static const Color cardWhite = Colors.white;
  static const Color secondaryText = Color(0xFF52635A);
  static const Color dividerColor = Color(0xFFE3E9E1);
  static const Color softYellow = Color(0xFFF2B632);
  static const Color gentleCoral = Color(0xFFB8473D);
  static const Color lavender = Color(0xFF7D62A8);
  static const Color successGreen = Color(0xFF2E8B57);
  static const Color creamBackground = Color(0xFFF7F8F1);
  static const Color cardBackground = Colors.white;

  // ── Derived / utility colours ────────────────────────────────────────────
  static const Color primary = forestGreen;
  static const Color onPrimary = Colors.white;
  static const Color surface = creamBackground;
  static const Color onSurface = Color(0xFF17281F);
  static const Color error = Color(0xFFB3261E);
  static const Color onError = Colors.white;
  static const Color scaffoldBg = creamBackground;

  /// Bundled rounded typeface (SIL Open Font License).
  static const String fontFamily = 'Nunito';

  // ── Font sizes (match Swift) ─────────────────────────────────────────────
  static const double fontSizeTitle = 28;
  static const double fontSizeHeadline = 22;
  static const double fontSizeBody = 17;
  static const double fontSizeCaption = 13;
  static const double fontSizeSmall = 12;

  // ── Font weights ─────────────────────────────────────────────────────────
  static const FontWeight weightBold = FontWeight.w900;
  static const FontWeight weightSemiBold = FontWeight.w800;
  static const FontWeight weightMedium = FontWeight.w700;
  static const FontWeight weightRegular = FontWeight.w400;

  // ── Padding (standard = 20) ──────────────────────────────────────────────
  static const double paddingStandard = 20;
  static const double paddingSmall = 12;
  static const double paddingMedium = 16;
  static const double paddingLarge = 24;
  static const double paddingXLarge = 32;

  // ── Border radii ─────────────────────────────────────────────────────────
  static const double radiusHero = 28;
  static const double radiusCard = 24;
  static const double radiusSmall = 16;
  static const double radiusButton = 20;
  static const double radiusDefault = 12;

  static const Color cardShadow = Color(0x120F4630);

  // ── Gradients ────────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [forestGreen, emerald],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmGradient = LinearGradient(
    colors: [warmBeige, lightGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient softGradient = LinearGradient(
    colors: [softBlue, lavender],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient forestGradient = LinearGradient(
    colors: [darkGreen, forestGreen],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── ThemeData ────────────────────────────────────────────────────────────
  static final ThemeData lightTheme = _buildLightTheme();

  static ThemeData _buildLightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: forestGreen,
      brightness: Brightness.light,
      primary: forestGreen,
      onPrimary: onPrimary,
      surface: surface,
      onSurface: onSurface,
      error: error,
      onError: onError,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: forestGreen,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: Colors.white,
        side: BorderSide(color: dividerColor),
        shape: StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: forestGreen,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: forestGreen,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: fontSizeTitle,
          fontWeight: weightBold,
          color: onSurface,
        ),
        displayMedium: TextStyle(
          fontSize: fontSizeHeadline,
          fontWeight: weightSemiBold,
          color: onSurface,
        ),
        displaySmall: TextStyle(
          fontSize: 20,
          fontWeight: weightSemiBold,
          color: onSurface,
        ),
        headlineLarge: TextStyle(
          fontSize: fontSizeHeadline,
          fontWeight: weightSemiBold,
          color: onSurface,
        ),
        headlineMedium: TextStyle(
          fontSize: 20,
          fontWeight: weightSemiBold,
          color: onSurface,
        ),
        headlineSmall: TextStyle(
          fontSize: 18,
          fontWeight: weightMedium,
          color: onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: fontSizeBody,
          fontWeight: weightRegular,
          color: onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          fontWeight: weightRegular,
          color: onSurface,
        ),
        bodySmall: TextStyle(
          fontSize: fontSizeCaption,
          fontWeight: weightRegular,
          color: secondaryText,
        ),
        labelLarge: TextStyle(
          fontSize: fontSizeBody,
          fontWeight: weightSemiBold,
          color: onPrimary,
        ),
        labelMedium: TextStyle(
          fontSize: fontSizeCaption,
          fontWeight: weightMedium,
          color: secondaryText,
        ),
        labelSmall: TextStyle(
          fontSize: fontSizeSmall,
          fontWeight: weightRegular,
          color: secondaryText,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: creamBackground,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSizeHeadline,
          fontWeight: weightSemiBold,
          color: onSurface,
        ),
        iconTheme: IconThemeData(color: onSurface),
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: dividerColor),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: forestGreen,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: paddingLarge,
            vertical: paddingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: fontSizeBody,
            fontWeight: weightSemiBold,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: forestGreen,
          side: const BorderSide(color: forestGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: paddingLarge,
            vertical: paddingMedium,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: fontSizeBody,
            fontWeight: weightSemiBold,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: paddingMedium,
          vertical: paddingMedium,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: Color(0xFFC9D6CC), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: Color(0xFFC9D6CC), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: forestGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: gentleCoral),
        ),
        labelStyle: const TextStyle(
          color: secondaryText,
          fontSize: fontSizeBody,
        ),
        hintStyle: const TextStyle(
          color: secondaryText,
          fontSize: fontSizeBody,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

/// Consistent, accessible recovery state for remote data screens.
class AppStatusPanel extends StatelessWidget {
  const AppStatusPanel({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: AppTheme.secondaryText,
            ),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(message, textAlign: TextAlign.center),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Cuba lagi'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Reusable buttons (PrimaryButton equivalent)
// ---------------------------------------------------------------------------

/// Primary filled button – main call-to-action.
class RoundedButton extends StatelessWidget {
  const RoundedButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    this.width,
    this.height = 56,
    this.isEnabled = true,
    this.isLoading = false,
  });

  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;
  final double? width;
  final double height;
  final bool isEnabled;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: SizedBox(
        width: width ?? double.infinity,
        child: FilledButton(
          onPressed: isEnabled && !isLoading ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: backgroundColor ?? AppTheme.forestGreen,
            foregroundColor: foregroundColor ?? Colors.white,
            minimumSize: Size(48, height),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: isLoading
              ? Semantics(
                  label: 'Sedang memproses',
                  liveRegion: true,
                  child: const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 22),
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: Text(text, textAlign: TextAlign.center)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Secondary (outlined / ghost) button.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.borderColor,
    this.foregroundColor,
    this.icon,
    this.width,
    this.height = 56,
    this.isEnabled = true,
  });

  final String text;
  final VoidCallback? onPressed;
  final Color? borderColor;
  final Color? foregroundColor;
  final IconData? icon;
  final double? width;
  final double height;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      child: OutlinedButton(
        onPressed: isEnabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: foregroundColor ?? AppTheme.forestGreen,
          side: BorderSide(color: borderColor ?? AppTheme.forestGreen),
          minimumSize: Size(48, height),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 22),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(text, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

/// Circular icon button for toolbars and cards.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.backgroundColor,
    this.iconColor,
    this.size = 48,
    this.iconSize = 24,
    this.elevation = 2,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final double iconSize;
  final double elevation;

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor ?? Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: elevation * 4,
              offset: Offset(0, elevation),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: iconColor ?? AppTheme.forestGreen,
          size: iconSize,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ScaleButton – tap-scale animation (matches iOS ScaleButtonStyle)
// ---------------------------------------------------------------------------

/// Wraps its child with a scale-down / scale-up animation on press.
class ScaleButton extends StatefulWidget {
  const ScaleButton({
    super.key,
    required this.onTap,
    required this.child,
    this.scaleDown = 0.95,
    this.duration = const Duration(milliseconds: 120),
  });

  final VoidCallback? onTap;
  final Widget child;
  final double scaleDown;
  final Duration duration;

  @override
  State<ScaleButton> createState() => _ScaleButtonState();
}

class _ScaleButtonState extends State<ScaleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scaleAnim = Tween<double>(
      begin: 1,
      end: widget.scaleDown,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          onHighlightChanged: (pressed) {
            if (MediaQuery.disableAnimationsOf(context)) return;
            pressed ? _controller.forward() : _controller.reverse();
          },
          child: AnimatedBuilder(
            animation: _scaleAnim,
            builder: (context, child) {
              return Transform.scale(scale: _scaleAnim.value, child: child);
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CardStyle – extension for applying ASD-friendly card decoration
// ---------------------------------------------------------------------------

extension CardStyle on Widget {
  /// Wraps the widget in a styled card matching the Rompin Forest Explorer
  /// design language (soft shadows, rounded corners, cream background).
  Widget cardStyle({
    double borderRadius = AppTheme.radiusCard,
    Color backgroundColor = AppTheme.cardBackground,
    EdgeInsets padding = const EdgeInsets.all(AppTheme.paddingStandard),
    EdgeInsets? margin,
    double elevation = 2,
  }) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppTheme.cardShadow,
            blurRadius: elevation * 7,
            offset: Offset(0, elevation * 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(padding: padding, child: this),
      ),
    );
  }
}
