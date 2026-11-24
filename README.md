# Workout Tracker

A personal gym workout tracker built with Flutter. It follows a fixed weekly split and logs every set with weight, reps and how hard each rep felt. It compares each exercise with earlier sessions, suggests the next weight and detects personal records. History (calendar and side-by-side comparison), progress analytics, bodyweight tracking and a training guide are included, and all data stays on the phone.

**Full description:** see [docs/PROJECT_SUMMARY.md](docs/PROJECT_SUMMARY.md) for the weekly plan, every feature, architecture, CI and known limitations.

## Install on Android

Download `workout-tracker.apk` from the [latest-apk release](https://github.com/nachiketa075/workout_tracker/releases/tag/latest-apk) and open it on the phone. A new APK is built automatically on every push to `main`.

## Run locally

```bash
flutter pub get
flutter run            # Android phone or emulator
flutter run -d chrome  # browser
flutter test           # test suite
```

Design tokens and theme details: [docs/antigravity_theme_prompt.md](docs/antigravity_theme_prompt.md).
