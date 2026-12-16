import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'package:namaz_vakti/main.dart';
import 'package:namaz_vakti/data/notifications.dart';
import 'package:namaz_vakti/data/prayer_service.dart';
import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/ui.dart';

const _appVersion = '2.0.2';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _player = AudioPlayer();
  bool _playing = false;

  static const _prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const _methods = <(int, String)>[
    (13, 'methodDiyanet'),
    (3, 'methodMwl'),
    (5, 'methodEgypt'),
    (4, 'methodMakkah'),
    (1, 'methodKarachi'),
    (7, 'methodTehran'),
  ];

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _rebuildApp() => NamazVaktiApp.rebuild(context);

  Future<void> _setLang(String code) async {
    await appStore.setLang(code);
    lang = code;
    Intl.defaultLocale = code;
    if (mounted) _rebuildApp();
  }

  Future<void> _playAdhan() async {
    if (_playing) {
      await _player.stop();
      setState(() => _playing = false);
      return;
    }
    setState(() => _playing = true);
    try {
      await _player.play(AssetSource('audio/adhan.mp3'));
      _player.onPlayerComplete.first.then((_) {
        if (mounted) setState(() => _playing = false);
      });
    } catch (_) {
      if (mounted) setState(() => _playing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            ScreenHeader(icon: Icons.settings, title: t('settings')),
            const SizedBox(height: 8),

            SectionHeader(t('notificationsTitle')),
            _card([
              _SwitchRow(
                icon: Icons.notifications_active,
                title: t('prayerNotifications'),
                subtitle: t('prayerNotificationsDesc'),
                value: appStore.notifications,
                onChanged: (v) async {
                  await appStore.setNotifications(v);
                  if (v) await PrayerNotifier.requestPermissions();
                  await PrayerService(appStore).rescheduleNotifications();
                  setState(() {});
                },
              ),
              if (appStore.notifications)
                _SwitchRow(
                  icon: Icons.vibration,
                  title: t('vibration'),
                  subtitle: t('vibrationDesc'),
                  value: appStore.vibration,
                  onChanged: (v) async {
                    await appStore.setVibration(v);
                    await PrayerService(appStore).rescheduleNotifications();
                    setState(() {});
                  },
                ),
            ]),

            SectionHeader(t('adhanSound')),
            _card([
              for (final p in _prayers)
                _NavRow(
                  icon: Icons.music_note,
                  title: t(
                    'soundSelection${p[0].toUpperCase()}${p.substring(1)}',
                  ),
                  trailing: _soundLabel(appStore.adhanFor(p)),
                  onTap: () => _pickSound(p),
                ),
              _NavRow(
                icon: _playing ? Icons.stop : Icons.play_arrow,
                title: t('playSound'),
                onTap: _playAdhan,
              ),
              _NavRow(
                icon: Icons.notifications_active_outlined,
                title: t('testNotification'),
                subtitle: t('testNotificationDesc'),
                onTap: _testNotification,
              ),
            ]),

            SectionHeader(t('widgets')),
            _card([
              _NavRow(
                icon: Icons.widgets_outlined,
                title: t('addWidget'),
                onTap: _showWidgetHelp,
              ),
            ]),

            SectionHeader(t('prayerSettings')),
            _card([
              _NavRow(
                icon: Icons.cloud,
                title: t('apiSource'),
                trailing: appStore.apiSource == 'aladhan'
                    ? t('sourceAladhan')
                    : t('sourceDiyanet'),
                onTap: _pickApiSource,
              ),
              _NavRow(
                icon: Icons.calculate,
                title: t('calculationMethod'),
                trailing: t(
                  _methods
                      .firstWhere(
                        (m) => m.$1 == appStore.calculationMethod,
                        orElse: () => _methods.first,
                      )
                      .$2,
                ),
                onTap: _pickMethod,
              ),
            ]),

            SectionHeader(t('appearance')),
            _card([
              _SwitchRow(
                icon: Icons.dark_mode,
                title: t('darkMode'),
                subtitle: t('darkModeDesc'),
                value: appStore.darkMode,
                onChanged: (v) async {
                  await appStore.setDarkMode(v);
                  setState(() {});
                  _rebuildApp();
                },
              ),
              _SwitchRow(
                icon: Icons.schedule,
                title: t('timeFormat'),
                subtitle: appStore.use24h ? t('time24h') : t('time12h'),
                value: appStore.use24h,
                onChanged: (v) async {
                  await appStore.setUse24h(v);
                  setState(() {});
                },
              ),
              _NavRow(
                icon: Icons.language,
                title: t('language'),
                trailing: appLanguages
                    .firstWhere(
                      (l) => l.$1 == appStore.lang,
                      orElse: () => appLanguages.first,
                    )
                    .$2,
                onTap: _pickLanguage,
              ),
            ]),

            SectionHeader(t('uiScale')),
            GlassCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.format_size, color: gold),
                      const SizedBox(width: 12),
                      Text(
                        t('uiScale'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(appStore.uiScale * 100).round()}%',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                  Slider(
                    value: appStore.uiScale,
                    min: 0.8,
                    max: 1.3,
                    divisions: 10,
                    activeColor: gold,
                    onChanged: (v) {
                      appStore.setUiScale(v);
                      setState(() {});
                      _rebuildApp();
                    },
                  ),
                ],
              ),
            ),

            SectionHeader(t('about')),
            _card([
              _NavRow(
                icon: Icons.star,
                title: t('rateApp'),
                subtitle: t('rateAppDesc'),
                onTap: _showNotAvailable,
              ),
              _NavRow(
                icon: Icons.share,
                title: t('shareApp'),
                subtitle: t('shareAppDesc'),
                onTap: () => SharePlus.instance.share(
                  ShareParams(
                    text:
                        '${t('shareText')}\nhttps://github.com/FurkanITSOLTUIONS/NamazVakti',
                  ),
                ),
              ),
              _NavRow(
                icon: Icons.privacy_tip,
                title: t('privacyPolicy'),
                onTap: _showNotAvailable,
              ),
              _NavRow(
                icon: Icons.info_outline,
                title: t('aboutApp'),
                subtitle: t('aboutAppDesc'),
                trailing: 'v$_appVersion',
                onTap: _showAbout,
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => GlassCard(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(children: children),
  );

  String _soundLabel(String value) {
    return value == 'adhan' ? t('adhanSound') : t('soundDefault');
  }

  void _showNotAvailable() {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t('notAvailable'))));
  }

  Future<void> _showAbout() {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('aboutApp')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${t('appName')} v$_appVersion'),
            const SizedBox(height: 8),
            Text(t('appName')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('close')),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSound(String prayer) async {
    final current = appStore.adhanFor(prayer);
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t('adhanSound')),
        children: [
          RadioGroup<String>(
            groupValue: current,
            onChanged: (v) => Navigator.pop(ctx, v),
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'default',
                  title: Text(t('soundDefault')),
                ),
                RadioListTile<String>(
                  value: 'adhan',
                  title: Text(
                    t(
                      'soundNasip${prayer[0].toUpperCase()}${prayer.substring(1)}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen != null) {
      await appStore.setAdhanFor(prayer, chosen);
      await PrayerService(appStore).rescheduleNotifications();
      setState(() {});
    }
  }

  Future<void> _showWidgetHelp() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('widgets')),
        content: Text(t('widgetHelp')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('close')),
          ),
        ],
      ),
    );
  }

  Future<void> _testNotification() async {
    final prayer = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t('testDialogTitle')),
        children: [
          for (final p in _prayers)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, p),
              child: Text(
                t('testNotificationFor').replaceAll('{prayer}', t(p)),
              ),
            ),
        ],
      ),
    );
    if (prayer == null) return;
    await PrayerNotifier.showTest(
      t('testNotification'),
      '${t(prayer)} · ${t('testNotificationDesc')}',
      vibration: appStore.vibration,
      prayerKey: appStore.adhanFor(prayer) != 'default' ? prayer : null,
    );
  }

  Future<void> _pickApiSource() async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t('apiSource')),
        children: [
          RadioGroup<String>(
            groupValue: appStore.apiSource,
            onChanged: (v) => Navigator.pop(ctx, v),
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'diyanet',
                  title: Text(t('sourceDiyanet')),
                ),
                RadioListTile<String>(
                  value: 'aladhan',
                  title: Text(t('sourceAladhan')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen != null) {
      await appStore.setApiSource(chosen);
      setState(() {});
    }
  }

  Future<void> _pickMethod() async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t('calculationMethod')),
        children: [
          RadioGroup<int>(
            groupValue: appStore.calculationMethod,
            onChanged: (v) => Navigator.pop(ctx, v),
            child: Column(
              children: [
                for (final m in _methods)
                  RadioListTile<int>(value: m.$1, title: Text(t(m.$2))),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen != null) {
      await appStore.setCalculationMethod(chosen);
      setState(() {});
    }
  }

  Future<void> _pickLanguage() async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(t('selectLanguage')),
        children: [
          RadioGroup<String>(
            groupValue: appStore.lang,
            onChanged: (v) => Navigator.pop(ctx, v),
            child: Column(
              children: [
                for (final l in appLanguages)
                  RadioListTile<String>(value: l.$1, title: Text(l.$2)),
              ],
            ),
          ),
        ],
      ),
    );
    if (chosen != null) await _setLang(chosen);
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: gold),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
      value: value,
      activeThumbColor: gold,
      onChanged: onChanged,
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: gold),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
      trailing: trailing == null
          ? const Icon(Icons.chevron_right, color: Colors.white38)
          : Text(
              trailing!,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
      onTap: onTap,
    );
  }
}
