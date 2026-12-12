import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:namaz_vakti/main.dart';
import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/ui.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  late int _count = appStore.tasbihCount;
  late int _target = appStore.tasbihTarget;
  bool _pressed = false;

  static const _presets = [33, 99, 100, 500, 1000];

  int get _cycles => _target == 0 ? 0 : _count ~/ _target;
  int get _inCycle => _target == 0 ? 0 : _count % _target;

  void _save() => appStore.setTasbih(_count, _target);

  void _tap() {
    HapticFeedback.lightImpact();
    setState(() => _count++);
    _save();
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('resetQ')),
        content: Text(t('resetConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('yes')),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _count = 0);
      _save();
    }
  }

  Future<void> _pickTarget() async {
    final ctrl = TextEditingController(text: '$_target');
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('setTarget')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                t('quickPresets'),
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final p in _presets)
                  ActionChip(
                    label: Text('$p'),
                    onPressed: () => Navigator.pop(ctx, p),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: t('enterTarget'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: Text(t('confirm')),
          ),
        ],
      ),
    );
    if (res != null && res > 0) {
      setState(() => _target = res);
      _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _target == 0 ? 0.0 : _inCycle / _target;
    return GradientBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ScreenHeader(
                icon: Icons.grid_view,
                title: t('tasbihTitle'),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _stat(t('target'), '$_target'),
                _stat(t('cycles'), '$_cycles'),
              ],
            ),
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: _tap,
                  onTapDown: (_) => setState(() => _pressed = true),
                  onTapUp: (_) => setState(() => _pressed = false),
                  onTapCancel: () => setState(() => _pressed = false),
                  child: AnimatedScale(
                    scale: _pressed ? 0.95 : 1.0,
                    duration: const Duration(milliseconds: 90),
                    child: Container(
                      width: 230,
                      height: 230,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [tealLight, teal, tealMid],
                          stops: [0.0, 0.6, 1.0],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 18,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.touch_app,
                            color: Colors.white.withValues(alpha: 0.85),
                            size: 34,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$_inCycle',
                            style: const TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t('tapToCount'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: gold,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                  onPressed: _confirmReset,
                  icon: const Icon(Icons.restart_alt),
                  label: Text(t('reset')),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: tealDark,
                  ),
                  onPressed: _pickTarget,
                  icon: const Icon(Icons.flag),
                  label: Text(t('setTarget')),
                ),
              ],
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
    children: [
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.75),
          fontSize: 12,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: const TextStyle(
          color: gold,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    ],
  );
}
