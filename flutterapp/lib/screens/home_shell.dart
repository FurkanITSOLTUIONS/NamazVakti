import 'package:flutter/material.dart';

import '../services/strings.dart';
import 'prayer_times_screen.dart';
import 'qibla_screen.dart';
import 'settings_screen.dart';
import 'tasbih_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [PrayerTimesScreen(), QiblaScreen(), TasbihScreen(), SettingsScreen()];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.access_time), label: t('tabPrayer')),
          NavigationDestination(icon: const Icon(Icons.explore), label: t('tabQibla')),
          NavigationDestination(icon: const Icon(Icons.grid_view), label: t('tabTasbih')),
          NavigationDestination(icon: const Icon(Icons.settings), label: t('tabSettings')),
        ],
      ),
    );
  }
}
