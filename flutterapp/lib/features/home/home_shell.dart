import 'package:flutter/material.dart';

import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/ui.dart';
import 'package:namaz_vakti/features/prayer/prayer_times_screen.dart';
import 'package:namaz_vakti/features/qibla/qibla_screen.dart';
import 'package:namaz_vakti/features/settings/settings_screen.dart';
import 'package:namaz_vakti/features/tasbih/tasbih_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [
    PrayerTimesScreen(),
    QiblaScreen(),
    TasbihScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tealDark,
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          _dest(Icons.access_time, 'tabPrayer'),
          _dest(Icons.explore, 'tabQibla'),
          _dest(Icons.grid_view, 'tabTasbih'),
          _dest(Icons.settings, 'tabSettings'),
        ],
      ),
    );
  }

  NavigationDestination _dest(IconData icon, String key) =>
      NavigationDestination(
        icon: Icon(icon, color: Colors.white.withValues(alpha: 0.7)),
        selectedIcon: Icon(icon, color: tealDark),
        label: t(key),
      );
}
