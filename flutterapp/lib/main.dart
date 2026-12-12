import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/app_store.dart';
import 'services/notifications.dart';
import 'services/strings.dart' as s;

const teal = Color(0xFF004D40);
const gold = Color(0xFFFFD700);

late AppStore appStore;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  appStore = await AppStore.open();
  s.lang = appStore.lang;
  await PrayerNotifier.init();
  runApp(const NamazVaktiApp());
}

class NamazVaktiApp extends StatefulWidget {
  const NamazVaktiApp({super.key});
  static void rebuild(BuildContext context) =>
      context.findAncestorStateOfType<NamazVaktiAppState>()?.refresh();
  @override
  State<NamazVaktiApp> createState() => NamazVaktiAppState();
}

class NamazVaktiAppState extends State<NamazVaktiApp> {
  void refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final dark = appStore.darkMode;
    return MaterialApp(
      title: 'Namaz Vakti',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: teal, primary: teal, secondary: gold),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          brightness: Brightness.dark,
          secondary: gold,
        ),
      ),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: HomeShell(key: ValueKey(s.lang)),
    );
  }
}
