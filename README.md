# Antra

**Antra** is a minimalist, OLED-dark fitness, GPS run tracking, and daily discipline tracker built with Flutter. Designed to be fast, lightweight, and offline-first — no accounts, no subscriptions, no ads, and no cloud backend required.

---

## Key Features

### Strength & Workout Tracking
- **Live Workout Mode:** Hold-to-complete sets with an independent 30-second anti-spam lock, pause/resume timer, adjustable rest countdown, sound + haptic rest alerts, workout notes, and accidental-exit confirmation.
- **Set Tags:** Mark sets as `Normal`, `Warmup`, `Failure`, or `Drop`. Warmup sets are automatically excluded from PRs and working volume.
- **Workout Builder:** Built-in `Push / Pull / Legs`, `Upper / Lower`, and `Full Body` splits, plus custom exercises, drag-to-reorder exercises and workouts, and one-tap duplication.
- **Smart Progression:** Planned workout reps/kg are respected per session alongside last-time hints and progressive overload suggestions.
- **Tools:** Built-in visual **Plate Calculator**, natural-language **Quick Log** parser (e.g. `3 sets of 12 push ups, 2x10 squats at 40 kg`), and an **Exercise Guide** library with form cues, common mistakes, alternatives, and trend charts (**Weight**, **Est. 1RM via Epley**, **Volume**, and **Max Reps** for bodyweight exercises).

### GPS Run, Walk & Cycling Tracker
- **Live Dark Street Map:** Interactive in-app **OpenStreetMap** (`flutter_map`) with a custom dark theme filter, glowing route polyline, start/current pins, numbered **km split markers**, recenter control, and an offline grid toggle.
- **Open in Google Maps:** One-tap handoff to the user's phone Google Maps app with sampled route waypoints and travel mode (`walking` / `bicycling`).
- **Live Metrics & Goals:** Distance, elapsed time, pace (`min/km`), elevation gain (with jitter filtering), estimated calories, pause/resume, smart GPS spike rejection, and optional distance/time goals.
- **Splits, PRs & GPX:** Automatic per-km splits with haptic/audio alerts, run personal bests (fastest `1 km`, estimated `5 km`, longest run/walk/ride), and **GPX** save/share export.

### History, Analytics & Discipline
- **Editable History:** Tap any workout or GPS session to edit its name, date, note, or individual sets, delete sets, export GPX, or hold-to-delete the entire session.
- **Interactive Stats:** 18-week consistency heatmap (tap any day for session/set/rest-day details), front/back muscle body map (tap any muscle group for 7-day working sets and last trained date), weekly comparisons, and bar charts.
- **Weekly Recap:** Browse current and previous weeks and export via the native **Share** sheet or save as a PNG card.
- **Gamification & Discipline:** XP & ranks (`Rookie`, `Iron`, `Ascended`) with a daily XP cap, optional weekly challenges, achievements, customizable **daily missions**, and **Rest Day** streak protection.
- **Body Log & Progress Photos:** Track weight and body measurements (`waist`, `chest`, `arms`, `thighs`, `body fat %`) with a trend chart, plus app-private progress photos with **side-by-side comparison** and date/weight overlays.

### Personalization & Data Ownership
- **6 OLED Accent Themes:** Ice, Mint, Amber, Coral, Violet, and Mono.
- **Portability:** Full JSON backup/restore (with schema & date validation plus automatic recovery snapshot), **CSV export** for spreadsheets, and **GPX export** for GPS routes.
- **Custom Branding:** Includes minimalist launcher icons (`mdpi`–`xxxhdpi`) and dark splash assets in `assets/icon/`.

---

## Project Structure

```text
lib/
  main.dart       # App shell, 4-tab navigation (Train, Run, History, You), live workout screen
  data.dart       # Store (ChangeNotifier), persistence, validation, XP/PRs/streaks, CSV/GPX/quick-log
  theme.dart      # OLED theme, 6 accent palettes, typography, haptics & sound helpers
  today.dart      # Streak header, rest-day toggle, customizable daily missions, 7-day summary
  builder.dart    # Workout editor, exercise picker, custom exercises, workout reordering
  run.dart        # GPS RunTracker (pause/resume, spike filtering, splits, calories, goals) & RunPage
  map_view.dart   # Dark OpenStreetMap view (flutter_map) + Google Maps deep-link launcher
  body.dart       # Body weight & measurements log + trend line chart
  more.dart       # Exercise guides, 1RM/reps charts, interactive stats, goals, recap, plate calc, session editor
  photos.dart     # Local progress photo gallery + side-by-side compare
  backup.dart     # JSON backup/restore, auto-recovery, CSV save/share
  extras.dart     # Micro-interactions (GlidingNav, SquashToggle, HoldToDelete, HeartPainter, RankCard)
  setup.dart      # 5-step onboarding flow
test/
  store_test.dart # Store, XP, lock, PR, backup, mission, body log & parser unit tests
  run_test.dart   # GPS lifecycle, pause/resume & Google Maps mode unit tests
assets/icon/      # Launcher mipmap PNGs, transparent logo, dark splash graphic
.github/workflows/build.yml  # Automated analyze, test & arm64 release APK pipeline
```

---

## Requirements

- **Flutter** `3.44+` (tested on `3.50.x` stable)
- **Dart** `^3.10.0`
- **Java 17** & Android SDK (for building APKs)

No backend server, database, or paid API keys are required.

---

## Quick Start (Local Development)

```bash
flutter pub get
flutter create --platforms=android --project-name antra --org com.yourcompany .
rm -f test/widget_test.dart analysis_options.yaml
flutter analyze --no-fatal-infos
flutter test
flutter run --dart-define=APP_ID=com.yourcompany.antra
```

To build a release APK locally:

```bash
flutter build apk --release --target-platform android-arm64 --dart-define=APP_ID=com.yourcompany.antra
```

---

## Rebranding & Configuration

Everything needed to rebrand the app lives in two places:

1. **App Name & Package ID:** Edit the top-level `env` block in `.github/workflows/build.yml`:
   ```yaml
   env:
     APP_NAME: Antra
     APP_ORG: com.antra
     APP_ID: com.antra.app
   ```
   `APP_ID` is passed via `--dart-define=APP_ID=...` and automatically sets the OpenStreetMap `userAgentPackageName` in `lib/map_view.dart`.
2. **Icons & Splash Screen:** Replace the PNG files inside `assets/icon/`.
3. **Default Accent Theme & Splits:** Edit `accentOptions` in `lib/theme.dart` and `splits` / `defaultMissions` in `lib/data.dart`.

---

## Automated CI Build & Optional Release Signing

Pushing to `main` runs `.github/workflows/build.yml`, which generates the Android project, applies permissions and custom icons/splash, runs `flutter analyze` and `flutter test`, builds an `arm64` release APK, and uploads it as the `antra-apk` artifact.

The build **works out of the box with no secrets configured**. To sign APKs with your own permanent production key (so updates install over previous versions), add these two base64-encoded repository secrets:

| Secret | Value |
|---|---|
| `SIGNING_KEY_B64` | Base64-encoded PKCS#8 private key (`.pk8`) |
| `SIGNING_CERT_B64` | Base64-encoded X.509 certificate (`.pem`) |

> Never commit private keys, keystores, or `.pem` files to git. `.gitignore` already excludes them.

---

## Privacy & Data Safety

Antra is offline-first and stores all workouts, body logs, missions, and progress photos locally on the user's device. There is no user account, no analytics SDK, no advertising SDK, and no backend server. See [PRIVACY.md](PRIVACY.md) for full details (ready to adapt for Google Play Data Safety declarations).

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## Ownership & License

Commercial license / ownership terms are set by the repository owner upon sale or transfer. All rights reserved unless otherwise agreed in writing.
