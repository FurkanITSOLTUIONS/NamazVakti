import 'package:flutter/material.dart';

import '../main.dart';
import '../services/ezanvakti_api.dart';
import '../services/strings.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, required this.today});
  final DayTimes? today;

  @override
  Widget build(BuildContext context) {
    final p = (today?.hicri ?? '').split('.');
    final hDay = p.length >= 3 ? int.tryParse(p[0]) : null;
    final hMonth = p.length >= 3 ? int.tryParse(p[1]) : null;
    final hYear = p.length >= 3 ? p[2] : '';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        title: Text(t('islamicCalendar')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (hDay != null && hMonth != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_month, color: teal),
                title: Text('$hDay ${hijriMonthName(hMonth)} $hYear',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(t('today')),
              ),
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(t('importantDates'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: teal)),
          ),
          for (final (month, day, names) in islamicEvents)
            Card(
              color: (hMonth == month && hDay == day) ? gold.withValues(alpha: 0.3) : null,
              child: ListTile(
                leading: Icon(
                  (hMonth == month && hDay == day) ? Icons.star : Icons.event,
                  color: teal,
                ),
                title: Text(names[lang] ?? names['en']!),
                subtitle: Text('$day ${hijriMonthName(month)}'),
              ),
            ),
        ],
      ),
    );
  }
}
