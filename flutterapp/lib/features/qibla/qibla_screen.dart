import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/ui.dart';

const _kaabaLat = 21.4225;
const _kaabaLon = 39.8262;

double qiblaBearing(double lat, double lon) {
  final phi1 = lat * math.pi / 180;
  final phi2 = _kaabaLat * math.pi / 180;
  final dLon = (_kaabaLon - lon) * math.pi / 180;
  final y = math.sin(dLon) * math.cos(phi2);
  final x =
      math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(dLon);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  double? _qibla;
  double? _heading;
  String? _status;
  StreamSubscription<CompassEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() => _status = t('gettingLocation'));
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _status = t('locationDenied'));
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() {
        _qibla = qiblaBearing(pos.latitude, pos.longitude);
        _status = null;
      });
    } catch (_) {
      if (mounted) setState(() => _status = t('locationDenied'));
    }

    final stream = FlutterCompass.events;
    if (stream == null) {
      if (mounted) setState(() => _status = t('noCompass'));
      return;
    }
    _sub = stream.listen((e) {
      final h = e.heading;
      if (h != null && mounted) setState(() => _heading = h);
    });
  }

  @override
  Widget build(BuildContext context) {
    final heading = _heading ?? 0;
    final qibla = _qibla;
    final aligned = qibla != null && (_qibla! - heading).abs() % 360 < 3;
    final size = math.min(MediaQuery.of(context).size.width - 64, 320.0);

    return GradientBackground(
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            children: [
              ScreenHeader(icon: Icons.explore, title: t('qibla')),
              const SizedBox(height: 20),
              if (_status != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _status!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              if (qibla != null) ...[
                SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: -heading * math.pi / 180,
                        child: CustomPaint(
                          size: Size(size, size),
                          painter: _DialPainter(),
                        ),
                      ),
                      Transform.rotate(
                        angle: (qibla - heading) * math.pi / 180,
                        child: CustomPaint(
                          size: Size(size, size),
                          painter: _NeedlePainter(aligned: aligned),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GlassCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _info(
                            t('currentDirection'),
                            _heading == null
                                ? '--'
                                : '${heading.toStringAsFixed(1)}°',
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          _info(
                            t('qiblaDirection'),
                            '${qibla.toStringAsFixed(1)}°',
                          ),
                        ],
                      ),
                      if (aligned) ...[
                        const SizedBox(height: 12),
                        Text(
                          t('aligned'),
                          style: const TextStyle(
                            color: gold,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _heading == null ? t('calibrating') : t('rotate'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: tealDark,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _init,
                    icon: const Icon(Icons.my_location),
                    label: Text(t('enableLocation')),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(String label, String value) => Column(
    children: [
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.8),
          fontSize: 12,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
}

class _DialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 6;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = tealDark
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    for (int deg = 0; deg < 360; deg += 5) {
      final a = deg * math.pi / 180;
      final major = deg % 30 == 0;
      final dir = Offset(math.sin(a), -math.cos(a));
      final outer = c + dir * (r - 8);
      final inner = c + dir * (r - 8 - (major ? 16 : 7));
      canvas.drawLine(
        outer,
        inner,
        Paint()
          ..color = major ? gold : Colors.white.withValues(alpha: 0.45)
          ..strokeWidth = major ? 2 : 1,
      );
    }

    const cardinals = {'N': 0, 'E': 90, 'S': 180, 'W': 270};
    cardinals.forEach((label, deg) {
      final a = deg * math.pi / 180;
      final pos = c + Offset(math.sin(a), -math.cos(a)) * (r - 38);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: deg == 0 ? const Color(0xFFFF5252) : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    });

    canvas.drawCircle(c, 5, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NeedlePainter extends CustomPainter {
  const _NeedlePainter({required this.aligned});
  final bool aligned;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final tip = c + Offset(0, -(r - 70));

    final rect = Rect.fromPoints(
      Offset(c.dx - 3, tip.dy),
      Offset(c.dx + 3, c.dy),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [goldDark, gold, goldLight],
        ).createShader(rect),
    );

    final head = Path()
      ..moveTo(tip.dx, tip.dy - 14)
      ..lineTo(tip.dx - 10, tip.dy + 8)
      ..lineTo(tip.dx + 10, tip.dy + 8)
      ..close();
    canvas.drawPath(
      head,
      Paint()..color = aligned ? const Color(0xFF69F0AE) : gold,
    );

    final kaaba = Rect.fromCenter(
      center: c + Offset(0, -(r - 46)),
      width: 26,
      height: 26,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaaba, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1A1A1A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaaba, const Radius.circular(3)),
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRect(
      Rect.fromLTWH(kaaba.left + 5, kaaba.center.dy, 7, kaaba.height / 2 - 2),
      Paint()..color = gold,
    );
  }

  @override
  bool shouldRepaint(covariant _NeedlePainter oldDelegate) =>
      oldDelegate.aligned != aligned;
}
