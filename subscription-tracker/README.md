# Subscription Tracker

Offline Android app: enter every subscription, get reminded before each deduction, and see what they add up to over 20 years.

- **Home:** what is still to be deducted this month, free trials ending, next payments
- **Calendar:** every deduction on its date
- **20 years:** stacked graph, switch subscriptions off, yearly price rise, compare with investing, and what the money could have bought
- **All:** by category, plus paused and cancelled ones with money saved
- **Widgets:** Next payments, and the 20-year total with its graph

## Install

Open this repository's **Releases** page and download the newest `SubscriptionTracker-v0.1.N.apk` (releases tagged `subscription-build-N`).

## Build

Every push to the `subscription-app` branch builds an APK through `.github/workflows/build-subscription-apk.yml`.
The `android/` folder is generated there; custom Android files live in `android_overrides/`.
It is signed with the same key as the Medicine Tracker (`../android_signing/release.jks`).
