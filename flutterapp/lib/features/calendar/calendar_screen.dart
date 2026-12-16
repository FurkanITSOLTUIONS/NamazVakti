import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:namaz_vakti/data/ezanvakti_api.dart';
import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/localizations.dart';
import 'package:namaz_vakti/core/ui.dart';

class HijriDate {
  const HijriDate(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;
}

HijriDate toHijri(DateTime g) {
  int y = g.year;
  int m = g.month;
  final d = g.day;
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  final jd =
      (365.25 * (y + 4716)).floor() +
      (30.6001 * (m + 1)).floor() +
      d +
      b -
      1524;

  int l = jd - 1948440 + 10632;
  final n = ((l - 1) / 10631).floor();
  l = l - 10631 * n + 354;
  final j =
      ((10985 - l) / 5316).floor() * ((50 * l) / 17719).floor() +
      (l / 5670).floor() * ((43 * l) / 15238).floor();
  l =
      l -
      ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
      (j / 16).floor() * ((15238 * j) / 43).floor() +
      29;
  final month = ((24 * l) / 709).floor();
  final day = l - ((709 * month) / 24).floor();
  final year = 30 * n + j - 30;
  return HijriDate(year, month, day);
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.today});
  final DayTimes? today;
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final List<_Upcoming> _upcoming = _compute();

  String get _locale => lang;

  List<_Upcoming> _compute() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final events = islamicEventsFor(lang);
    final out = <_Upcoming>[];
    for (final e in events) {
      for (int i = 0; i <= 400; i++) {
        final g = start.add(Duration(days: i));
        final h = toHijri(g);
        if (h.month == e.month && h.day == e.day) {
          out.add(_Upcoming(e, g, h));
          break;
        }
      }
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  (int, int, String)? _todayHijri() {
    final raw = widget.today?.hicri;
    if (raw != null && raw.isNotEmpty) {
      final p = raw.split('.');
      if (p.length >= 3) {
        final d = int.tryParse(p[0]);
        final m = int.tryParse(p[1]);
        if (d != null && m != null) return (d, m, p[2]);
      }
    }
    final h = toHijri(DateTime.now());
    return (h.day, h.month, '${h.year}');
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final th = _todayHijri();
    final greg = DateFormat('d MMMM yyyy, EEEE', _locale).format(now);

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(t('islamicCalendar')), centerTitle: true),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            GlassCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: gold.withValues(alpha: 0.2),
                        ),
                        child: const Icon(
                          Icons.calendar_month,
                          color: gold,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('today'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              greg,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (th != null)
                              Text(
                                '${th.$1} ${hijriMonthName(th.$2)} ${th.$3}',
                                style: const TextStyle(
                                  color: gold,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SectionHeader(t('importantDates')),
            for (final u in _upcoming)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _eventCard(u),
              ),
          ],
        ),
      ),
    );
  }

  Widget _eventCard(_Upcoming u) {
    final dateStr = DateFormat('d MMMM yyyy', _locale).format(u.date);
    final days = u.date.difference(DateTime.now()).inDays;
    final isSoon = days >= 0 && days <= 7;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: isSoon ? gold.withValues(alpha: 0.15) : null,
      borderAlpha: isSoon ? 0.4 : 0.2,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
            ),
            child: Center(
              child: Text(
                '${u.date.day}',
                style: const TextStyle(
                  color: gold,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.event.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  dateStr,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${u.hijri.day} ${hijriMonthName(u.hijri.month)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _Upcoming {
  _Upcoming(this.event, this.date, this.hijri);
  final IslamicEvent event;
  final DateTime date;
  final HijriDate hijri;
}
