import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

import '../main.dart';
import '../services/strings.dart';

const _kaabaLat = 21.4225;
const _kaabaLon = 39.8262;

/// Great-circle initial bearing from (lat, lon) to the Kaaba, in degrees 0..360.
double qiblaBearing(double lat, double lon) {
  final phi1 = lat * math.pi / 180;
  final phi2 = _kaabaLat * math.pi / 180;
  final dLon = (_kaabaLon - lon) * math.pi / 180;
  final y = math.sin(dLon) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(dLon);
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
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() => _status = t('locationDenied'));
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
    final aligned = _qibla != null &&
        _heading != null &&
        _angleDiff(_qibla! - _heading!) .abs() < 3;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        title: Text(t('qibla')),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _init),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (_status != null) Text(_status!, textAlign: TextAlign.center),
            if (_qibla != null) ...[
              Text('${_qibla!.toStringAsFixed(1)}°',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: teal)),
              const SizedBox(height: 16),
              SizedBox(
                width: 260,
                height: 260,
                child: Stack(alignment: Alignment.center, children: [
                  // Dial rotates with the device heading so north stays on top.
                  Transform.rotate(
                    angle: -(_heading ?? 0) * math.pi / 180,
                    child: CustomPaint(size: const Size(260, 260), painter: _DialPainter()),
                  ),
                  // Needle points to the Qibla relative to the device.
                  Transform.rotate(
                    angle: ((_qibla ?? 0) - (_heading ?? 0)) * math.pi / 180,
                    child: Icon(Icons.navigation,
                        size: 120, color: aligned ? Colors.green : gold),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              Text(
                _heading == null ? t('calibrating') : (aligned ? t('aligned') : t('rotate')),
                textAlign: TextAlign.center,
                style: TextStyle(color: aligned ? Colors.green : null, fontWeight: FontWeight.w600),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  static double _angleDiff(double a) {
    var d = (a + 540) % 360 - 180;
    return d;
  }
}

class _DialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ring = Paint()
      ..color = teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(c, r - 2, ring);
    final tick = Paint()..color = teal..strokeWidth = 2;
    for (var i = 0; i < 360; i += 15) {
      final a = i * math.pi / 180;
      final len = i % 90 == 0 ? 18.0 : 8.0;
      canvas.drawLine(
        c + Offset(math.sin(a), -math.cos(a)) * (r - 6),
        c + Offset(math.sin(a), -math.cos(a)) * (r - 6 - len),
        tick,
      );
    }
    final tp = TextPainter(
      text: const TextSpan(text: 'N', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 20)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, 8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
