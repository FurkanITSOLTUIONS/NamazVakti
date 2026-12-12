import 'package:flutter/material.dart';

import '../main.dart';
import '../services/strings.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  late int _count = appStore.tasbihCount;
  late int _target = appStore.tasbihTarget;

  static const _presets = [33, 99, 100, 500, 1000];

  void _save() => appStore.setTasbih(_count, _target);

  void _tap() {
    setState(() {
      _count++;
      if (_count >= _target) {
        // Completed a cycle: keep counting; cycles shown separately.
      }
    });
    _save();
  }

  void _reset() {
    setState(() => _count = 0);
    _save();
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(t('resetQ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(t('yes'))),
        ],
      ),
    );
    if (ok == true) _reset();
  }

  Future<void> _pickTarget() async {
    final ctrl = TextEditingController(text: '$_target');
    final res = await showDialog<int>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(t('setTarget')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 8, children: [
            for (final p in _presets)
              ActionChip(label: Text('$p'), onPressed: () => Navigator.pop(context, p)),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: t('target')),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(context, int.tryParse(ctrl.text)),
            child: const Text('OK'),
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
    final cycles = _target == 0 ? 0 : _count ~/ _target;
    final inCycle = _target == 0 ? 0 : _count % _target;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        title: Text(t('tasbihTitle')),
        actions: [
          IconButton(icon: const Icon(Icons.flag), tooltip: t('setTarget'), onPressed: _pickTarget),
          IconButton(icon: const Icon(Icons.restart_alt), tooltip: t('reset'), onPressed: _confirmReset),
        ],
      ),
      body: Column(children: [
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _stat(t('target'), '$_target'),
          _stat(t('cycles'), '$cycles'),
        ]),
        const SizedBox(height: 16),
        Expanded(
          child: Center(
            child: GestureDetector(
              onTap: _tap,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [teal, Color(0xFF00695C)]),
                  boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black26)],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$inCycle',
                      style: const TextStyle(fontSize: 72, fontWeight: FontWeight.bold, color: gold)),
                  Text('$_count', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 6),
                  Text(t('tapToCount'), style: const TextStyle(color: Colors.white)),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _stat(String label, String value) => Column(children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: teal)),
      ]);
}
