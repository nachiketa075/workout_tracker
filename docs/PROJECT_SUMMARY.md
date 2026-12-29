# Workout Tracker: Project Summary

_Last updated: 30 Dec 2026 (weekly plan). Other sections are based on `main` at commit `9a88087` (24 Nov 2026)._

## What it is

A personal gym workout tracker built with **Flutter** for Android, which also runs on the web. It follows a fixed weekly training split. For every exercise you log weight, reps and how hard each rep felt (easy / medium / hard). The app then:
- compares each exercise with your earlier sessions,
- suggests whether to increase, maintain or reduce the weight,
- detects personal records, and
- shows your progress over time.

All data stays on the phone. No account or server is needed.

- **Repository:** `github.com/nachiketa075/workout_tracker` (default branch `main`)
- **Install:** every push to `main` builds an APK and publishes it to the `latest-apk` GitHub release.
  - `workout-tracker.apk`: about 22 MB, for 64-bit phones.
  - `workout-tracker-old-32bit-phones.apk`: for older 32-bit phones.

## Weekly plan (current)

| Day | Workout | Exercises (sets × reps) |
|---|---|---|
| Monday | Back + Forearms | Deadlift 3 × 5, Pull-Ups 4 × 6–10, Dumbbell Row / Seated Cable Row 4 × 8–12, Lat Pulldown 3 × 8–12, Wrist Curl 2 × 12–15, Reverse Wrist Curl 2 × 12–15, Plank 3 × 30 sec |
| Tuesday | Chest + Shoulders | Incline Dumbbell Press 3 × 6–10, Flat Bench Press 3 × 8–10, Weighted Dips 3 × 6–10, Dumbbell Shoulder Press 3 × 8–10, Dumbbell Lateral Raise 3 × 12–15, Lying Leg Raise 3 × 10–12 |
| Wednesday | Biceps + Triceps | Barbell Curl 4 × 8–10, Hammer Curl 3 × 10–12, Triceps Pushdown 4 × 10–12, Overhead Dumbbell Triceps Extension 3 × 10–12, Crunches 3 × 15 |
| Thursday | Legs | Barbell Back Squat 4 × 6–8, Leg Press 3 × 10–12, Seated Leg Curl 3 × 10–12, Seated Calf Raise 4 × 12–15, Bodyweight Squats 2 × 20–25, Side Plank 2 × 20 sec per side |
| Friday | Back + Rear Delts | T-Bar Row 4 × 8–10, Chin-Ups 4 × 6–10, Seated Cable Row 3 × 10–12, Dumbbell Rear Delt Fly 3 × 12–15, Dumbbell Shrugs 3 × 12–15, Hanging Knee Raise 3 × 8–10 |
| Saturday | Chest + Shoulders | Flat Bench Press 4 × 6–8, Incline Bench Press 2 × 8–10, Push-Ups 2 × 10–20, Dumbbell Shoulder Press 2 × 10–12, Dumbbell Lateral Raise 3 × 12–15, Walking Lunges 3 × 10 per leg, Crunches 3 × 15 |
| Sunday | Complete Rest | – |

- **Wednesday order** alternates by ISO week: Week A (odd weeks) does triceps first, Week B (even weeks) does biceps first. Crunches always come last.
- **Push-Ups and Pull-Ups:** Pull-Ups are part of Monday's workout and Push-Ups part of Saturday's (stop 1–2 reps before failure). On every other day, Sunday included, each is an optional extra, added from the Today tab with **+ Push-Ups / + Pull-Ups**.
- **Timed exercises:** Plank and Side Plank are logged by entering the seconds held in the reps field (Side Plank per side). **Weighted Dips:** log only the added weight.
- **Plan changes keep your history:** dropped exercises are soft-deleted, and renamed days keep their earlier titles so older sessions still match.

## Features

### Today
- Today's workout from the plan, with a **date switcher**: past workouts up to 365 days back can be viewed, edited, added or deleted.
- **Bodyweight check-in**, with a link to bodyweight history.
- **Exercise cards** show "Last" and "2 sessions ago", plus an overload suggestion (↑ increase / → maintain / ↓ reduce).
- **Complete Workout** saves the session and detects personal records (weight, rep and volume PRs).

### Exercise logging
- **Set entry:** weight, total reps, and an easy / medium / hard split of the reps; sets can be edited or deleted.
- **Drop sets:** a drop set is one set made of a main stage plus any number of drops. Its volume counts every stage; PRs use the main stage only.
- **Barbell / rod weight:** a default bar weight is set in Settings, so you only enter the plates. Each exercise can have its own custom bar.
- **"Last time" quick-fill:** chips show the previous session's sets; one tap fills weight, reps and effort.
- **Rest timer:** 1m / 90s / 2m / 3m presets, starts automatically after a set, and has pause, +15s and reset. It vibrates when the rest is over and keeps running across screens.
- **Progress chart and stats:** per-exercise chart over recent sessions, estimated 1RM, and PR history.

### History
- **Summary:** lifetime totals for workouts, sets and volume.
- **Calendar:** month view with trained days marked; tap a day to open that workout.
- **Workout list:** newest first. Each detail screen shows every set, the PRs earned and that day's bodyweight, and the workout can be deleted.
- **Compare sessions:** pick a routine and how many recent sessions to compare (2–6 or All).
  - *Summary* view: best set, volume and % change per session.
  - *Set by set* view: a grid with arrows against the same set last time.

### Progress
- **Personal records** list, plus PR history per exercise.
- **Bodyweight history:** 7D / 30D / 90D / All, an animated chart, average / lowest / highest, and swipe to delete.
- **Training analytics:**
  - day streak (current and best)
  - workouts this week
  - 30-day volume
  - weekly volume chart for the last 8 weeks
  - top strength gains, ranked by estimated 1RM

### Guide
- Training intensity guide.
- Muscle anatomy atlas for 12 groups: chest, back, shoulders, biceps, triceps, forearms, quadriceps, hamstrings, glutes, adductors/abductors, calves, abs/core.
- Exercise guide pages for the exercises in the plan.

### Settings
- **Black & White theme:** a grayscale dark mode.
- **Default barbell / rod weight.**
- **Backup & Restore:**
  - save a backup file, or copy it as text;
  - restore from a file or from pasted text, choosing **Merge** or **Replace**;
  - a damaged backup changes nothing.
- **Sample data:** loads 8 weeks of realistic workouts to try the app, or clears all data.

### Design and animations
- **Look:** clean light theme with a royal-blue accent (`#1D63EB`), white rounded cards and navy text, plus a pure grayscale Black & White mode. Full tokens are in `docs/antigravity_theme_prompt.md`.
- **Motion:**
  - slide and fade page transitions, and a fade when switching tabs
  - cards that rise in one after another
  - numbers that count up
  - bars that grow, and charts whose lines draw themselves

## Technical overview

- **Language and framework:** Flutter 3.47 and Dart 3.13, with Material 3.
- **Structure:** feature-first `lib/features/<feature>/{data,domain,presentation}`, plus shared `lib/core/` (theme, widgets, animations, database, persistence).
  - Features: today, logging, workouts, history, progress, bodyweight, achievements, guide, settings, demo, navigation.
  - Navigation has 5 tabs: Today, History, Progress, Guide, Settings.
- **Storage:** a SQLite database through **Drift**, currently schema **v3**.
  - Tables: sessions, session exercises, sets (including drop stages), draft sets, personal records, bodyweight, settings, plan days, plan exercises and meta.
  - Every user-data row has `createdAt` / `updatedAt` / `deletedAt`, so a later cloud sync can be added.
  - Older data stored with `shared_preferences` is migrated automatically.
  - On the web the app uses its own storage layer.
- **Main packages:**
  - `drift`, `drift_flutter`: database
  - `path_provider`: file locations
  - `file_picker`: backup files
  - `shared_preferences`: legacy storage, migrated from
  - `package_info_plus`, `crypto`, `clock`
- **Tests:** 34 test files covering the plan, logging, PRs, progression, comparison, analytics, persistence and migrations, backup, layout on 320 px phones, and more. Run them with `flutter test`.
- **CI** (`.github/workflows/build-apk.yml`):
  - runs on pushes to `main` and `claude/**`;
  - builds split-per-CPU release APKs and publishes them to the `latest-apk` release;
  - signs with a permanent key when the secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD` are set, and otherwise with a temporary debug key.

## Run locally

```bash
git clone https://github.com/nachiketa075/workout_tracker.git
cd workout_tracker
flutter pub get
flutter run            # on a connected Android phone or emulator
flutter run -d chrome  # in the browser
flutter test           # run the test suite
```

## Known limitations and next steps

- **No permanent signing key yet:** until the two GitHub secrets are added, a new APK may refuse to install over an older one ("App not installed"). Uninstalling to fix that wipes the app's data, so make a backup first.
- **No cloud sync or login yet:** data lives only on the phone. The planned next step is Google sign-in with Firebase (Firestore free tier), and the database already has sync timestamps ready for it.
- **Android application ID** is still `com.example.workout_tracker`. It must be changed before any Play Store release.
- **README.md** is still the default Flutter template. This summary is the up-to-date description.
