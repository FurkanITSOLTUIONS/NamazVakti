import 'dart:async';

import 'package:flutter/material.dart';

import '../main.dart';
import '../services/app_store.dart';
import '../services/ezanvakti_api.dart';
import '../services/location_resolver.dart';
import '../services/notifications.dart';
import '../services/prayer_service.dart';
import '../services/strings.dart';
import 'calendar_screen.dart';
import 'place_picker_screen.dart';

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});
  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> with WidgetsBindingObserver {
  final _service = PrayerService(appStore);
  LoadedPrayers? _data;
  String? _error;
  bool _loading = true;
  bool _monthly = false;
  DateTime? _lastLoad;
  Timer? _tick;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check location when the app returns to foreground (e.g. after travel).
    if (state == AppLifecycleState.resumed &&
        (_lastLoad == null || DateTime.now().difference(_lastLoad!) > const Duration(minutes: 30))) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        _lastLoad = DateTime.now();
      });
      if (appStore.notifications) {
        await PrayerNotifier.scheduleDays(data.days);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '${t('error')}\n$e';
        _loading = false;
      });
    }
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.of(context).push<ResolvedLocation>(
      MaterialPageRoute(builder: (_) => PlacePickerScreen(source: _service.api)),
    );
    if (picked == null) return;
    await _service.useManual(picked);
    await _load();
  }

  Future<void> _useGps() async {
    final saved = appStore.location;
    await appStore.saveLocation(SavedLocation(
      useGps: true,
      locationId: saved.locationId,
      label: saved.label,
      city: saved.city,
      country: saved.country,
    ));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        title: Text(t('appName')),
        actions: [
          IconButton(
            tooltip: t('islamicCalendar'),
            icon: const Icon(Icons.event),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CalendarScreen(today: _data?.today)),
            ),
          ),
          IconButton(
            tooltip: t('refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading && _data == null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Text(t('loading')),
      ]));
    }
    if (_error != null && _data == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: _load, child: Text(t('retry'))),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _pickLocation, child: Text(t('changeLocation'))),
          ]),
        ),
      );
    }

    final data = _data!;
    final today = data.today;
    final next = today == null ? null : _nextPrayer(data.days, today);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _locationCard(data),
          const SizedBox(height: 10),
          if (today != null && next != null) _nextCard(next),
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(t('daily'))),
              ButtonSegment(value: true, label: Text(t('monthly'))),
            ],
            selected: {_monthly},
            onSelectionChanged: (v) => setState(() => _monthly = v.first),
          ),
          const SizedBox(height: 10),
          if (_monthly) _monthlyTable(data.days) else if (today != null) ..._dailyRows(today),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  Widget _locationCard(LoadedPrayers data) {
    final saved = appStore.location;
    return Card(
      child: ListTile(
        leading: Icon(saved.useGps ? Icons.my_location : Icons.place, color: teal),
        title: Text(data.location.label, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(data.fromGps ? t('useGps') : t('changeLocation')),
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'gps') _useGps();
            if (v == 'pick') _pickLocation();
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'gps', child: Text(t('useGps'))),
            PopupMenuItem(value: 'pick', child: Text(t('changeLocation'))),
          ],
        ),
      ),
    );
  }

  Widget _nextCard(_Next next) {
    final remain = next.at.difference(_now);
    final h = remain.inHours;
    final m = remain.inMinutes % 60;
    final sec = remain.inSeconds % 60;
    final hijri = _hijriText(_data?.today?.hicri);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [teal, Color(0xFF00695C)]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: [
        if (hijri.isNotEmpty)
          Text(hijri, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 6),
        Text(t('nextPrayer'), style: const TextStyle(color: Colors.white70)),
        Text(t(next.key), style: const TextStyle(color: gold, fontSize: 26, fontWeight: FontWeight.bold)),
        Text(next.time, style: const TextStyle(color: Colors.white, fontSize: 18)),
        const SizedBox(height: 8),
        Text(
          '${t('remaining')}: ${_two(h)}:${_two(m)}:${_two(sec)}',
          style: const TextStyle(color: Colors.white, fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ]),
    );
  }

  List<Widget> _dailyRows(DayTimes d) {
    final times = [d.imsak, d.gunes, d.ogle, d.ikindi, d.aksam, d.yatsi];
    final current = _nextPrayer(_data!.days, d);
    return [
      for (var i = 0; i < prayerKeys.length; i++)
        Card(
          color: current != null && current.key == prayerKeys[i] ? gold.withValues(alpha: 0.25) : null,
          child: ListTile(
            leading: Icon(_iconFor(i), color: teal),
            title: Text(t(prayerKeys[i]), style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: Text(times[i],
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: teal)),
          ),
        ),
    ];
  }

  Widget _monthlyTable(List<DayTimes> days) {
    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(teal.withValues(alpha: 0.12)),
          columns: [
            DataColumn(label: Text(t('date'))),
            for (final k in prayerKeys) DataColumn(label: Text(t(k))),
          ],
          rows: [
            for (final d in days)
              DataRow(cells: [
                DataCell(Text(d.miladi.substring(0, 5))),
                DataCell(Text(d.imsak)),
                DataCell(Text(d.gunes)),
                DataCell(Text(d.ogle)),
                DataCell(Text(d.ikindi)),
                DataCell(Text(d.aksam)),
                DataCell(Text(d.yatsi)),
              ]),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(int i) => const [
        Icons.nightlight_round,
        Icons.wb_sunny_outlined,
        Icons.wb_sunny,
        Icons.wb_twilight,
        Icons.brightness_3,
        Icons.bedtime,
      ][i];

  /// Next prayer across midnight, using today's and tomorrow's times.
  _Next? _nextPrayer(List<DayTimes> days, DayTimes today) {
    final now = _now;
    final idx = days.indexOf(today);
    final tomorrow = (idx >= 0 && idx + 1 < days.length) ? days[idx + 1] : null;
    final list = [
      (prayerKeys[0], today.imsak, false),
      (prayerKeys[1], today.gunes, false),
      (prayerKeys[2], today.ogle, false),
      (prayerKeys[3], today.ikindi, false),
      (prayerKeys[4], today.aksam, false),
      (prayerKeys[5], today.yatsi, false),
      if (tomorrow != null) (prayerKeys[0], tomorrow.imsak, true),
    ];
    for (final (key, time, isTomorrow) in list) {
      final at = _at(time, isTomorrow ? now.add(const Duration(days: 1)) : now);
      if (at != null && at.isAfter(now)) {
        // Sunrise is not a prayer, skip it.
        if (key == 'sunrise') continue;
        return _Next(key, time, at);
      }
    }
    return null;
  }

  DateTime? _at(String hhmm, DateTime base) {
    final p = hhmm.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return DateTime(base.year, base.month, base.day, h, m);
  }

  /// API gives "d.M.yyyy" (e.g. "27.5.1447") -> "27 Recep 1447"
  String _hijriText(String? hicri) {
    if (hicri == null || hicri.isEmpty) return '';
    final p = hicri.split('.');
    if (p.length < 3) return hicri;
    final m = int.tryParse(p[1]) ?? 0;
    return '${p[0]} ${hijriMonthName(m)} ${p[2]}';
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}

class _Next {
  final String key;
  final String time;
  final DateTime at;
  _Next(this.key, this.time, this.at);
}
