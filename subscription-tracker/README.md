# Subscription Tracker

Offline Android app: enter every subscription, get reminded before each deduction, and see what they add up to over 20 years.

- **Welcome:** three pages: what it does, a slider to try the 20-year maths, then your name, currency and sky
- **Home:** what is still to be deducted this month, free trials ending, next payments
- **Calendar:** every deduction on its date
- **20 years:** stacked graph, switch subscriptions off, yearly price rise, compare with investing, and what the money could have bought
- **Wallet:** every subscription as a coloured card, plus paused and cancelled ones with money saved
- **Widgets:** Next payments, and the 20-year total with its graph

## Install

Open this repository's **Releases** page and download the newest `SubscriptionTracker-v2.0.N.apk` (releases tagged `subscription-build-N`).

## Credits

Geist typeface (SIL Open Font Licence) and Phosphor icons (MIT). Licences are in `assets/fonts/`.

## Build

Every push to the `subscription-app` branch builds an APK through `.github/workflows/build-subscription-apk.yml`.
The `android/` folder is generated there; custom Android files live in `android_overrides/`.
It is signed with the same key as the Medicine Tracker (`../android_signing/release.jks`).
