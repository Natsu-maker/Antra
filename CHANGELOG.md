# Changelog

## 2.0.0 — 2026-12-28

### Highlights
- **Commercial-ready clean architecture:** Removed external AI/API dependencies and simplified navigation into 4 focused tabs (`Train`, `Run`, `History`, `You`). Configurable package ID (`APP_ORG` / `APP_ID`), optional CI release signing, hardened `.gitignore`, and store-ready `PRIVACY.md`.
- **Live Maps & Run Tracker:**
  - Interactive dark-styled OpenStreetMap view (`flutter_map`) with route glow, start/end pins, numbered km split markers, recenter control, and offline grid toggle.
  - One-tap **Open in Google Maps** route launcher with sampled waypoints and activity travel mode.
  - Pause/resume, smarter GPS spike filtering, elevation gain, calorie estimate, per-km splits with haptic/audio alerts, distance/time targets, run personal bests (`1 km`, est. `5 km`, longest), and GPX save/share.
- **Workout & Training Upgrades:**
  - Independent 30-second rest lock, end-workout confirmation, rest-timer sound & haptic alert, and per-session planned reps/kg handling.
  - Set tags (`Normal`, `Warmup`, `Failure`, `Drop`) with warmup exclusion from PRs and working volume.
  - Workout duplication and drag-to-reorder list, visual **Plate Calculator**, improved **Quick Log** parser (with XP rewards), and **Weight / Est. 1RM (Epley) / Volume / Reps** progress charts.
- **History, Stats, Body & Photos:**
  - Full History editing (title, date, note, individual sets, delete sets, hold-to-delete session).
  - Interactive 18-week consistency heatmap (with rest days) and tappable front/back muscle body map.
  - Multi-week **Weekly Recap** with native **Share** sheet and PNG export.
  - Customizable daily missions & **Rest Day** streak protection.
  - New **Body log** (weight, waist, chest, arms, thighs, body fat %, trend chart).
  - **Progress photos** side-by-side compare with date and closest logged body weight overlay.
- **Visuals, Exports & Quality:**
  - 6 selectable OLED accent themes (`Ice`, `Mint`, `Amber`, `Coral`, `Violet`, `Mono`).
  - Custom minimalist launcher icons (`mdpi`–`xxxhdpi`) and dark splash screen.
  - CSV history export alongside stricter JSON backup/restore validation.
  - Added `flutter analyze` and expanded unit test coverage (`test/store_test.dart`, `test/run_test.dart`).
