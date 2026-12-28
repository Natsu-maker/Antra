# Privacy Policy — Antra

*Last updated: December 2026*

Antra is designed to be offline-first and privacy-respecting. This document summarizes how data is handled so publishers can adapt it for Google Play / app store listings.

## Data Storage
- **Stored locally on device only:** Profile metrics (age, gender, height, weight, goal), workout plans, exercise history, personal records, daily missions, rest days, body measurements, and app settings are stored locally using `shared_preferences`.
- **Progress photos:** Stored strictly inside the app's private documents directory (`photos/`). They are excluded from Android auto-backup (`android:allowBackup="false"`) and from JSON backups. Uninstalling the app or using **Hold to delete all data and photos** permanently removes them.
- **No backend / no accounts:** Antra has no remote servers, user accounts, analytics SDKs, crash-reporting SDKs, advertising IDs, or AI API integrations.

## Permissions & Network Usage
- **Location (`ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `FOREGROUND_SERVICE_LOCATION`):** Used solely while the user actively records a Run, Walk, or Cycling session to measure distance, elevation, pace, splits, and route coordinates. Routes remain on the device unless the user explicitly exports or opens them externally.
- **Internet (`INTERNET`):** Used solely to fetch map tiles from OpenStreetMap (`tile.openstreetmap.org`) when the in-app street map view is enabled. Users can switch to the offline grid view at any time.
- **External Links (`Google Maps`):** Tapping **Open in Google Maps** opens the route coordinates in the user's external Google Maps app via a standard URL intent.
- **Camera / Photos:** Used only when the user explicitly adds a progress photo.
- **Exports & Sharing:** JSON backups, CSV history exports, GPX route exports, and Weekly Recap PNGs are generated and shared only when triggered by the user.

## Data Deletion
Users can delete individual sessions, body logs, or photos inside the app, or wipe all local data and photos at once from **You → Hold to delete all data and photos**.
