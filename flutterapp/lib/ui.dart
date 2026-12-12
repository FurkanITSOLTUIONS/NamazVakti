import 'package:flutter/material.dart';

// Turk-Islamic palette (matches the original Jetpack Compose app).
const teal = Color(0xFF009688);
const tealDark = Color(0xFF004D40);
const tealMid = Color(0xFF00796B);
const tealLight = Color(0xFF26A69A);
const gold = Color(0xFFFFD700);
const goldDark = Color(0xFFC5A000);
const goldLight = Color(0xFFFFE57F);
const offWhite = Color(0xFFF5F5F5);
const textPrimary = Color(0xFF212121);
const textSecondary = Color(0xFF757575);
const errorRed = Color(0xFFB00020);

const tealGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [teal, tealDark],
);

/// Full-screen turquoise -> deep-teal gradient with the optional faint
/// geometric pattern used by the prayer-times screen.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child, this.pattern = false});
  final Widget child;
  final bool pattern;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: tealGradient),
      child: Stack(
        children: [
          if (pattern)
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _PatternPainter())),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.05);
    const step = 60.0;
    for (var x = 0.0; x <= size.width + step; x += step) {
      for (var y = 0.0; y <= size.height + step; y += step) {
        final path = Path()
          ..moveTo(x + step / 2, y)
          ..lineTo(x + step, y + step / 2)
          ..lineTo(x + step / 2, y + step)
          ..lineTo(x, y + step / 2)
          ..close();
        canvas.drawPath(path, stroke);
        canvas.drawCircle(Offset(x + step / 2, y + step / 2), 2, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Translucent "glass" card used all over the original UI.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.alpha = 0.15,
    this.radius = 16,
    this.borderAlpha = 0.2,
    this.color,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double alpha;
  final double radius;
  final double borderAlpha;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Colors.white.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: borderAlpha)),
      ),
      child: child,
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

/// Centered icon+title header with a divider, as used by Qibla / Tasbih /
/// Settings in the original app.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: gold, size: 28),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Divider(color: Colors.white.withValues(alpha: 0.2), height: 1),
      ],
    );
  }
}
