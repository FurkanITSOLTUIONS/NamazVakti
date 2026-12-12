import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'package:namaz_vakti/features/home/home_shell.dart';
import 'package:namaz_vakti/core/app_store.dart';
import 'package:namaz_vakti/data/notifications.dart';
import 'package:namaz_vakti/core/strings.dart' as s;
import 'package:namaz_vakti/core/ui.dart';

late AppStore appStore;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  appStore = await AppStore.open();
  final deviceLanguage =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final savedLanguage = appStore.savedLang;
  final language =
      savedLanguage ??
      (s.appLanguages.any((entry) => entry.$1 == deviceLanguage)
          ? deviceLanguage
          : 'tr');
  if (savedLanguage == null) {
    await appStore.setLang(language);
  }
  s.lang = language;
  for (final entry in s.appLanguages) {
    await initializeDateFormatting(entry.$1, null);
  }
  Intl.defaultLocale = language;
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: tealDark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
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
      title: s.t('appName'),
      debugShowCheckedModeBanner: false,
      theme: _lightTheme(),
      darkTheme: _darkTheme(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(appStore.uiScale)),
          child: child!,
        );
      },
      home: HomeShell(key: ValueKey(s.lang)),
    );
  }
}

ThemeData _lightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: teal,
    primary: teal,
    secondary: gold,
  ).copyWith(surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: offWhite,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: Colors.white,
      iconTheme: IconThemeData(color: Colors.white),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    navigationBarTheme: _navTheme(),
    switchTheme: _switchTheme(),
    sliderTheme: _sliderTheme(),
  );
}

ThemeData _darkTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: gold,
      onPrimary: tealDark,
      secondary: tealLight,
      onSecondary: tealDark,
      tertiary: goldDark,
      onTertiary: tealDark,
      surface: teal,
      onSurface: Colors.white,
      error: errorRed,
      onError: Colors.white,
    ),
    scaffoldBackgroundColor: tealDark,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: Colors.white,
      iconTheme: IconThemeData(color: Colors.white),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    navigationBarTheme: _navTheme(),
    switchTheme: _switchTheme(),
    sliderTheme: _sliderTheme(),
  );
}

NavigationBarThemeData _navTheme() => NavigationBarThemeData(
  backgroundColor: tealDark,
  indicatorColor: gold,
  height: 72,
  labelTextStyle: WidgetStateProperty.resolveWith((states) {
    final selected = states.contains(WidgetState.selected);
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: selected ? gold : Colors.white.withValues(alpha: 0.7),
    );
  }),
  iconTheme: WidgetStateProperty.resolveWith((states) {
    final selected = states.contains(WidgetState.selected);
    return IconThemeData(
      color: selected ? tealDark : Colors.white.withValues(alpha: 0.7),
    );
  }),
);

SwitchThemeData _switchTheme() => SwitchThemeData(
  thumbColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.selected) ? gold : null,
  ),
  trackColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.selected)
        ? gold.withValues(alpha: 0.5)
        : null,
  ),
);

SliderThemeData _sliderTheme() => SliderThemeData(
  activeTrackColor: gold,
  thumbColor: gold,
  inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
  overlayColor: gold.withValues(alpha: 0.2),
);
