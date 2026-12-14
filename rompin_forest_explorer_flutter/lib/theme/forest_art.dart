import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Static, decorative rainforest scene. It is drawn once, has no animation
/// (calm for sensory-sensitive users) and is hidden from screen readers.
class ForestScene extends StatelessWidget {
  const ForestScene({super.key, this.night = false});

  /// Deep-green variant for use behind white text.
  final bool night;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _ForestPainter(night: night),
        size: Size.infinite,
      ),
    ),
  );
}

class _ForestPainter extends CustomPainter {
  const _ForestPainter({required this.night});
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xFF14513A), Color(0xFF1D6B4A)]
              : const [Color(0xFFD5EFE3), Color(0xFFFFF3D6)],
        ).createShader(Offset.zero & size),
    );

    final sun = Offset(w * .82, h * .27);
    final r = h * .13;
    final glow = night ? const Color(0xFFFFE29A) : const Color(0xFFFFC94D);
    canvas.drawCircle(
      sun,
      r * 1.9,
      Paint()..color = glow.withValues(alpha: .18),
    );
    canvas.drawCircle(
      sun,
      r,
      Paint()..color = glow.withValues(alpha: night ? .75 : 1),
    );

    final layers = night
        ? const [Color(0xFF237A56), Color(0xFF18603F), Color(0xFF0F4630)]
        : const [Color(0xFFA9D8BE), Color(0xFF5FAE86), Color(0xFF2B7A55)];
    _hill(canvas, size, .62, .10, layers[0]);
    for (final t in const [(.07, .64, .26), (.33, .60, .22), (.60, .68, .27)]) {
      _pine(canvas, Offset(w * t.$1, h * t.$2), h * t.$3, layers[0]);
    }
    _hill(canvas, size, .76, -.09, layers[1]);
    for (final t in const [(.17, .80, .34), (.47, .74, .25), (.91, .82, .38)]) {
      _round(canvas, Offset(w * t.$1, h * t.$2), h * t.$3, layers[1]);
    }
    _hill(canvas, size, .91, .07, layers[2]);
    for (final t in const [(.03, .96, .40), (.74, .94, .30), (.99, .98, .36)]) {
      _pine(canvas, Offset(w * t.$1, h * t.$2), h * t.$3, layers[2]);
    }
  }

  void _hill(Canvas c, Size s, double y, double bend, Color color) {
    final path = Path()
      ..moveTo(0, s.height * y)
      ..cubicTo(
        s.width * .3,
        s.height * (y - bend),
        s.width * .65,
        s.height * (y + bend),
        s.width,
        s.height * (y - bend * .4),
      )
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }

  void _pine(Canvas c, Offset base, double h, Color color) {
    final paint = Paint()..color = color;
    c.drawRect(
      Rect.fromLTWH(base.dx - h * .04, base.dy - h * .2, h * .08, h * .3),
      paint,
    );
    for (var i = 0; i < 3; i++) {
      final top = base.dy - h + i * h * .23;
      final half = h * (.17 + i * .06);
      c.drawPath(
        Path()
          ..moveTo(base.dx, top)
          ..lineTo(base.dx + half, top + h * .4)
          ..lineTo(base.dx - half, top + h * .4)
          ..close(),
        paint,
      );
    }
  }

  void _round(Canvas c, Offset base, double h, Color color) {
    final paint = Paint()..color = color;
    c.drawRect(
      Rect.fromLTWH(base.dx - h * .04, base.dy - h * .5, h * .08, h * .6),
      paint,
    );
    c.drawCircle(base.translate(0, -h * .72), h * .28, paint);
    c.drawCircle(base.translate(-h * .2, -h * .52), h * .21, paint);
    c.drawCircle(base.translate(h * .2, -h * .52), h * .21, paint);
  }

  @override
  bool shouldRepaint(_ForestPainter oldDelegate) => oldDelegate.night != night;
}

/// Rounded deep-forest banner with the scene behind [child].
class ForestBanner extends StatelessWidget {
  const ForestBanner({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 22, 20, 46),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppTheme.radiusHero),
    child: Stack(
      children: [
        const Positioned.fill(child: ForestScene(night: true)),
        // Keeps white copy readable where it crosses the sun and hills.
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xCC0F4630), Color(0x330F4630)],
              ),
            ),
          ),
        ),
        Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    ),
  );
}
