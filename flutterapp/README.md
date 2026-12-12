# Namaz Vakti

Flutter app for daily prayer times, qibla direction, tasbih and the Hijri calendar.

## Features

- Daily and monthly prayer times with a live countdown.
- GPS location and manual province/district selection.
- Qibla compass and digital tasbih counter.
- Hijri calendar with Islamic events.
- Adhan playback and prayer notifications.
- Turkish, English, Arabic, German, French and Dutch.
- iOS home-screen widget.

## Structure

```
lib/
  core/       settings, translations, shared UI, widget bridge
  data/       API, location, prayer service, notifications
  features/   prayer, qibla, tasbih, calendar, settings, location
  main.dart   app entry point
```

## Build

```bash
flutter pub get
flutter build apk --release
flutter build ios --release --no-codesign
```

## Release signing

Android release builds read `android/key.properties` when present and fall back
to the debug key otherwise. See [SIGNING.md](../SIGNING.md) for iOS.
