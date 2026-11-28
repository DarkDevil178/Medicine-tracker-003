# #003 Medicine Tracker

Offline Android app that reminds the whole family to take their medicines.

## Install on your phone

1. Open the **Releases** page of this repository on your phone.
2. Download the newest `MedicineTracker003-v0.1.N.apk`.
3. Tap it and allow "Install unknown apps" when asked. If Play Protect warns, choose **Install anyway**.

Every push to `main` builds a new APK automatically (GitHub Actions, about 10 minutes).
Updates install over the old app and keep your data.

## Build phases

| Phase | Contents | Status |
| --- | --- | --- |
| 1 · Core | Profiles, add-medicine wizard, all frequency types, Today and Medicines screens, 5 themes | Done |
| 2 · Call-style alarm | Full-screen ring, Take all, snooze 10 → 5 min, missed doses, reliability center | Done |
| 3 · Tracking | Refill alerts, Calendar, Stats, nightly summary, late-dose nudge | Done |
| 4 · Records | Reports storage, doctor report PDF, appointments, backup and restore | Done |
| 5 · Polish | 6 languages, widget, elderly mode, streaks, emergency card | Done |

## Project layout

- `lib/` – Flutter app code
- `android_signing/release.jks` – release signing key (password is the `KEYSTORE_PASSWORD` repository secret)
- `tool/patch_android.py` – applies signing and app settings to the Android files that CI generates
- `.github/workflows/build-apk.yml` – builds and publishes the APK

The `android/` folder is generated in CI with `flutter create`; custom Android files go in `android_overrides/`.
