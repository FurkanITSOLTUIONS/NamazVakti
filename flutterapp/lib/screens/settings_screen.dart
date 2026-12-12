import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../main.dart';
import '../services/app_store.dart';
import '../services/notifications.dart';
import '../services/strings.dart';
import 'place_picker_screen.dart';
import '../services/ezanvakti_api.dart';
import '../services/location_resolver.dart';
import '../services/prayer_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _api = EzanVaktiApi();

  void _refresh() => setState(() {});

  Future<void> _setLang(String v) async {
    await appStore.setLang(v);
    lang = v;
    if (!mounted) return;
    NamazVaktiApp.rebuild(context);
  }

  Future<void> _toggleNotifications(bool v) async {
    await appStore.setNotifications(v);
    if (v) {
      await PrayerNotifier.requestPermissions();
    } else {
      await PrayerNotifier.cancelAll();
    }
    _refresh();
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.of(context).push<ResolvedLocation>(
      MaterialPageRoute(builder: (_) => PlacePickerScreen(source: _api)),
    );
    if (picked == null) return;
    await PrayerService(appStore).useManual(picked);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final loc = appStore.location;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        title: Text(t('settings')),
      ),
      body: ListView(children: [
        _section(t('appearance')),
        SwitchListTile(
          title: Text(t('darkMode')),
          value: appStore.darkMode,
          onChanged: (v) async {
            await appStore.setDarkMode(v);
            if (!context.mounted) return;
            NamazVaktiApp.rebuild(context);
          },
        ),
        ListTile(
          title: Text(t('language')),
          trailing: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'tr', label: Text('TR')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {lang},
            onSelectionChanged: (v) => _setLang(v.first),
          ),
        ),
        _section(t('notifications')),
        SwitchListTile(
          title: Text(t('notifications')),
          subtitle: Text(t('notificationsDesc')),
          value: appStore.notifications,
          onChanged: _toggleNotifications,
        ),
        _section(t('location')),
        SwitchListTile(
          title: Text(t('useGps')),
          value: loc.useGps,
          onChanged: (v) async {
            await appStore.saveLocation(SavedLocation(
              useGps: v,
              locationId: loc.locationId,
              label: loc.label,
              city: loc.city,
              country: loc.country,
            ));
            _refresh();
          },
        ),
        ListTile(
          leading: const Icon(Icons.place),
          title: Text(t('changeLocation')),
          subtitle: Text(loc.label ?? '-'),
          onTap: _pickLocation,
        ),
        _section(t('about')),
        ListTile(
          leading: const Icon(Icons.share),
          title: Text(t('shareApp')),
          subtitle: Text(t('shareText')),
          onTap: () => SharePlus.instance.share(ShareParams(text: t('shareText'))),
        ),
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Namaz Vakti'),
          subtitle: Text('Version 1.1.0'),
        ),
      ]),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
        child: Text(title,
            style: const TextStyle(color: teal, fontWeight: FontWeight.bold, fontSize: 14)),
      );
}
