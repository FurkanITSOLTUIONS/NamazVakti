# Namaz Vakitleri

Modern Flutter port of the original Kotlin/Compose **NamazVakti** prayer-times app.
One always-latest release carries both the Android APK and the unsigned iOS IPA.

## Download

| Platform | File | Link |
| --- | --- | --- |
| Android | `NamazVakti.apk` | https://github.com/FurkanITSOLTUIONS/NamazVakti/releases/latest/download/NamazVakti.apk |
| iOS | `NamazVakti.ipa` (unsigned) | https://github.com/FurkanITSOLTUIONS/NamazVakti/releases/latest/download/NamazVakti.ipa |

Every run updates the same `latest` release, so these links never change.

### Android

1. Download the APK.
2. Allow "Install unknown apps" for your browser/file manager.
3. Open the APK and install.

### iOS (unsigned IPA)

The IPA is **not signed**. Use one of:

- **TrollStore** — iOS 16.0–16.6.1 / 17.0 (permanent, no 3-app limit, keeps entitlements).
- **SideStore / AltStore / Sideloadly** — newer iOS with a free Apple ID (3 apps, 7-day refresh) or a paid Apple Developer account.
- **Xcode** — open `flutterapp/ios/Runner.xcworkspace` and run on a device.

Full step-by-step guide, download links and troubleshooting: **[SIGNING.md](SIGNING.md)**.

> iPhone 12 on iOS 16 → TrollStore. iOS 27 → paid account, or SideStore with a
> second free Apple ID. See the release notes for a SideStore Anisette hint.
> The widget needs App Groups, which requires TrollStore or a paid account; on a
> free Apple ID the app installs but the widget may be a placeholder.

## Features

- Daily and monthly prayer times, live countdown to the next prayer.
- Location selection (district picker) with accurate GPS refresh.
- Qibla compass, tasbih counter, Hijri calendar with Islamic events.
- Adhan playback and per-prayer notification sounds, vibration toggle.
- 12/24-hour clock, dark mode, UI scale.
- **Languages:** Türkçe, English, العربية, Deutsch, Français, Nederlands.
- **iOS home-screen widget** (small/medium): next prayer + today's times.
- Material design matching the original Compose look (teal gradient, gold accents, glass cards).

## Project layout

```
flutterapp/   Flutter app (Android + iOS, widget extension, release workflow)
prayerapp/    Original Kotlin/Compose Android source (design + data reference)
.github/      GitHub Actions: APK + unsigned IPA → rolling "latest" release
```

## Build locally

```bash
cd flutterapp
flutter pub get
flutter build apk --release          # Android
flutter build ios --release --no-codesign
```

`release.yml` builds both on every push that touches `flutterapp/**` and publishes
them to the `latest` release. `build-ios.yml` is a manual-only helper.
