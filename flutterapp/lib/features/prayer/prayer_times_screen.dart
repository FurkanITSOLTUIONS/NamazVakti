import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:namaz_vakti/main.dart';
import 'package:namaz_vakti/core/app_store.dart';
import 'package:namaz_vakti/data/ezanvakti_api.dart';
import 'package:namaz_vakti/data/location_resolver.dart';
import 'package:namaz_vakti/data/notifications.dart';
import 'package:namaz_vakti/data/prayer_service.dart';
import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/widget_bridge.dart';
import 'package:namaz_vakti/core/ui.dart';
import 'package:namaz_vakti/features/calendar/calendar_screen.dart';
import 'package:namaz_vakti/features/location/place_picker_screen.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});
  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen>
    with WidgetsBindingObserver {
  final _service = PrayerService(appStore);
  LoadedPrayers? _data;
  String? _error;
  bool _loading = true;
  bool _monthly = false;
  DateTime? _lastLoad;
  Timer? _tick;
  DateTime _now = DateTime.now();

  String get _locale => lang;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        (_lastLoad == null ||
            DateTime.now().difference(_lastLoad!) >
                const Duration(minutes: 30))) {
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await _service.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        _lastLoad = DateTime.now();
      });
      _pushWidget(data);
      if (appStore.notifications) {
        await PrayerNotifier.scheduleDays(
          data.days,
          vibration: appStore.vibration,
          useAdhan: (k) => appStore.adhanFor(k) != 'default',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _openLocation() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('changeLocation')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.my_location),
              title: Text(t('useGps')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(ctx, 'gps'),
            ),
            ListTile(
              leading: const Icon(Icons.place),
              title: Text('${t('pickCity')} / ${t('pickDistrict')}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(ctx, 'pick'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('cancel')),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'gps') {
      final saved = appStore.location;
      await appStore.saveLocation(
        SavedLocation(
          useGps: true,
          locationId: saved.locationId,
          label: saved.label,
          city: saved.city,
          country: saved.country,
        ),
      );
      await _load();
    } else {
      final picked = await Navigator.of(context).push<ResolvedLocation>(
        MaterialPageRoute(
          builder: (_) => PlacePickerScreen(source: _service.api),
        ),
      );
      if (picked == null) return;
      await _service.useManual(picked);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      pattern: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _appBar(),
        body: _body(),
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    final label = _data?.location.label;
    return AppBar(
      centerTitle: true,
      automaticallyImplyLeading: false,
      leadingWidth: 56,
      leading: const Padding(
        padding: EdgeInsets.only(left: 14),
        child: Icon(Icons.access_time, color: Color(0xFF4CAF50)),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            t('prayerTimesTitle'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (label != null && label.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: t('monthly'),
          icon: Icon(
            _monthly ? Icons.calendar_view_day : Icons.calendar_month,
            color: Colors.white,
          ),
          onPressed: () => setState(() => _monthly = !_monthly),
        ),
        IconButton(
          tooltip: t('changeLocation'),
          icon: const Icon(Icons.location_on, color: Colors.white),
          onPressed: _openLocation,
        ),
      ],
    );
  }

  Widget _body() {
    if (_loading && _data == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    if (_data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _errorCard(_error ?? t('error'), withRetry: true),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _monthly ? _monthlyView() : _dailyView(),
    );
  }

  Widget _errorCard(String message, {bool withRetry = false}) {
    return GlassCard(
      color: const Color(0xFFEF5350).withValues(alpha: 0.2),
      borderAlpha: 0,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFEF9A9A)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
          if (withRetry) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _openLocation,
                  child: Text(
                    t('changeLocation'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _load,
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: tealDark,
                  ),
                  child: Text(t('retry')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _dailyView() {
    final data = _data!;
    final today = data.today ?? (data.days.isNotEmpty ? data.days.first : null);
    final hijri = _hijriParts(today?.hicri);
    final next = _nextInfo();
    final rows = <_PrayerRow>[
      _PrayerRow(
        'fajr',
        Icons.wb_twilight,
        const Color(0xFF80CBC4),
        today?.imsak,
      ),
      _PrayerRow(
        'sunrise',
        Icons.wb_sunny,
        const Color(0xFFFFE082),
        today?.gunes,
        info: true,
      ),
      _PrayerRow(
        'dhuhr',
        Icons.brightness_5,
        const Color(0xFFFFF176),
        today?.ogle,
      ),
      _PrayerRow(
        'asr',
        Icons.brightness_6,
        const Color(0xFFFFD54F),
        today?.ikindi,
      ),
      _PrayerRow(
        'maghrib',
        Icons.brightness_7,
        const Color(0xFFFFB74D),
        today?.aksam,
      ),
      _PrayerRow(
        'isha',
        Icons.nights_stay,
        const Color(0xFF9FA8DA),
        today?.yatsi,
      ),
    ];
    return SingleChildScrollView(
      key: const ValueKey('daily'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        children: [
          if (hijri != null && hijri.$2 == 9) _ramadanBanner(),
          _clockCard(hijri),
          const SizedBox(height: 14),
          _wisdomCard(),
          const SizedBox(height: 14),
          if (next != null) ...[_nextCard(next), const SizedBox(height: 12)],
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: _prayerRow(r),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: _errorCard(_error!),
            ),
        ],
      ),
    );
  }

  Widget _ramadanBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: teal.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.star, color: gold),
          const SizedBox(width: 8),
          Text(
            t('ramadanKareem'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.star, color: gold),
        ],
      ),
    );
  }

  Widget _clockCard((int, int, String)? hijri) {
    return GlassCard(
      child: Column(
        children: [
          Text(
            _clockText(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            DateFormat('dd MMMM yyyy, EEEE', _locale).format(_now),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          if (hijri != null) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CalendarScreen(today: _data?.today),
                ),
              ),
              child: Text(
                '${hijri.$1} ${hijriMonthName(hijri.$2)} ${hijri.$3}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: gold.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _wisdomCard() {
    return GlassCard(
      child: Row(
        children: [
          const Icon(Icons.book, color: gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              dailyWisdomFor(_now.day),
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.95),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nextCard(_NextInfo n) {
    return GlassCard(
      child: Column(
        children: [
          Text(
            t('nextPrayer'),
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t(n.key),
            style: const TextStyle(
              color: gold,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            appStore.formatHm(n.time),
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: n.progress,
              minHeight: 8,
              color: gold,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(height: 10),
          _Pulse(
            child: Text(
              _fmtDuration(n.remaining),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _prayerRow(_PrayerRow p) {
    final alpha = p.info ? 0.7 : 1.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: p.info ? 0.05 : 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: p.info ? 0.08 : 0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.color.withValues(alpha: 0.2),
            ),
            child: Icon(p.icon, color: p.color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t(p.key),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: alpha),
              ),
            ),
          ),
          Text(
            p.time == null ? '--:--' : appStore.formatHm(p.time!),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white.withValues(alpha: alpha),
            ),
          ),
        ],
      ),
    );
  }

  Widget _monthlyView() {
    final days = _data!.days;
    if (days.isEmpty) {
      return Center(
        child: Text(t('loading'), style: const TextStyle(color: Colors.white)),
      );
    }
    final groups = <String, List<DayTimes>>{};
    final months = <DateTime>[];
    for (final d in days) {
      final dt = _parseMiladi(d.miladi);
      if (dt == null) continue;
      final key = '${dt.year}-${dt.month}';
      if (!groups.containsKey(key)) {
        months.add(DateTime(dt.year, dt.month));
        groups[key] = [];
      }
      groups[key]!.add(d);
    }
    final today = _data!.today;
    return ListView(
      key: const ValueKey('monthly'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        for (final m in months) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Text(
              DateFormat('MMMM yyyy', _locale).format(m),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: gold,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: [
                _cell(t('date')),
                _cell(t('fajr')),
                _cell(t('sunrise')),
                _cell(t('dhuhr')),
                _cell(t('asr')),
                _cell(t('maghrib')),
                _cell(t('isha')),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final d in groups['${m.year}-${m.month}']!) _monthRow(d, today),
        ],
      ],
    );
  }

  Widget _monthRow(DayTimes d, DayTimes? today) {
    final dt = _parseMiladi(d.miladi);
    final isToday = today != null && today.miladi == d.miladi;
    final disp = dt == null
        ? d.miladi
        : '${dt.day} ${DateFormat('MMM', _locale).format(dt)}';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: isToday
            ? const Color(0xFFFFD54F).withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: isToday
            ? Border.all(color: const Color(0xFFFFD54F).withValues(alpha: 0.45))
            : null,
      ),
      child: Row(
        children: [
          _cell(disp),
          _cell(d.imsak),
          _cell(d.gunes),
          _cell(d.ogle),
          _cell(d.ikindi),
          _cell(d.aksam),
          _cell(d.yatsi),
        ],
      ),
    );
  }

  Widget _cell(String text) => Expanded(
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white, fontSize: 10),
    ),
  );

  _NextInfo? _nextInfo() {
    final data = _data;
    final today = data?.today;
    if (data == null || today == null) return null;
    final now = _now;
    final base = DateTime(now.year, now.month, now.day);
    final seq = <(String, String, DateTime)>[];
    void add(String key, String time, DateTime day) {
      final at = _at(time, day);
      if (at != null) seq.add((key, time, at));
    }

    add('fajr', today.imsak, base);
    add('dhuhr', today.ogle, base);
    add('asr', today.ikindi, base);
    add('maghrib', today.aksam, base);
    add('isha', today.yatsi, base);
    final idx = data.days.indexOf(today);
    final tomorrow = (idx >= 0 && idx + 1 < data.days.length)
        ? data.days[idx + 1]
        : null;
    if (tomorrow != null) {
      add('fajr', tomorrow.imsak, base.add(const Duration(days: 1)));
    }

    for (int i = 0; i < seq.length; i++) {
      final item = seq[i];
      if (!item.$3.isAfter(now)) continue;
      DateTime prevAt;
      if (i == 0) {
        prevAt =
            _at(today.yatsi, base.subtract(const Duration(days: 1))) ??
            item.$3.subtract(const Duration(hours: 5));
      } else {
        prevAt = seq[i - 1].$3;
      }
      final total = item.$3.difference(prevAt).inMilliseconds;
      final passed = now.difference(prevAt).inMilliseconds;
      final progress = total <= 0 ? 0.0 : (passed / total).clamp(0.0, 1.0);
      return _NextInfo(
        key: item.$1,
        time: item.$2,
        at: item.$3,
        progress: progress.toDouble(),
        remaining: item.$3.difference(now),
      );
    }
    return null;
  }

  void _pushWidget(LoadedPrayers data) {
    final today = data.today;
    if (today == null) return;
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    final entries = <(String, String, DateTime)>[
      ('fajr', today.imsak, base),
      ('dhuhr', today.ogle, base),
      ('asr', today.ikindi, base),
      ('maghrib', today.aksam, base),
      ('isha', today.yatsi, base),
    ];
    final idx = data.days.indexOf(today);
    if (idx >= 0 && idx + 1 < data.days.length) {
      entries.add((
        'fajr',
        data.days[idx + 1].imsak,
        base.add(const Duration(days: 1)),
      ));
    }
    final times = <Map<String, dynamic>>[];
    for (final e in entries) {
      final at = _at(e.$2, e.$3);
      if (at == null) continue;
      times.add({
        'name': t(e.$1),
        'time': appStore.formatHm(e.$2),
        'epoch': at.millisecondsSinceEpoch ~/ 1000,
      });
    }
    final th = _hijriParts(today.hicri);
    WidgetBridge.update(
      location: data.location.label,
      hijri: th == null ? '' : '${th.$1} ${hijriMonthName(th.$2)} ${th.$3}',
      times: times,
    );
  }

  DateTime? _at(String hhmm, DateTime day) {
    final p = hhmm.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  DateTime? _parseMiladi(String s) {
    final p = s.split('.');
    if (p.length != 3) return null;
    final d = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final y = int.tryParse(p[2]);
    if (d == null || m == null || y == null) return null;
    return DateTime(y, m, d);
  }

  (int, int, String)? _hijriParts(String? hicri) {
    if (hicri == null || hicri.isEmpty) return null;
    final p = hicri.split('.');
    if (p.length < 3) return null;
    final d = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (d == null || m == null) return null;
    return (d, m, p[2]);
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _fmtDuration(Duration d) {
    final s = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    return '${_two(h)}:${_two(m)}:${_two(sec)}';
  }

  String _clockText() {
    if (appStore.use24h) return DateFormat('HH:mm:ss').format(_now);
    return DateFormat('h:mm:ss a').format(_now);
  }
}

class _PrayerRow {
  const _PrayerRow(
    this.key,
    this.icon,
    this.color,
    this.time, {
    this.info = false,
  });
  final String key;
  final IconData icon;
  final Color color;
  final String? time;
  final bool info;
}

class _NextInfo {
  const _NextInfo({
    required this.key,
    required this.time,
    required this.at,
    required this.progress,
    required this.remaining,
  });
  final String key;
  final String time;
  final DateTime at;
  final double progress;
  final Duration remaining;
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.7, end: 1.0).animate(_c),
      child: widget.child,
    );
  }
}
