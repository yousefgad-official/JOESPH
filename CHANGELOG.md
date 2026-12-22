# Changelog

## 0.2.3

- **Every digit on every screen is Latin (0-9).** The owner's decision of
  22 December 2026: the app reads the same as the rest of his work, in both
  languages, on every surface — prayer times, counters, dates, amounts, the
  tasbeeh total, the change log. The Arabic-Indic forms are still accepted
  where a user types them (a phone keyboard on an Arabic layout produces them)
  and are never drawn. The two a11y gates that used to hold the opposite rule
  now hold this one, on the same fourteen screens and the same deep surfaces.
- **A day cell in the month grid is 48 high**, Material's minimum touch target
  (it was 44, which passes WCAG and not Material).

## 0.2.2

- **"Use my location" on the prayer screen.** One press reads the phone's own
  position once, through the platform location service, and works the prayer
  times and the Qibla out from it. No network, no server, no position leaves
  the device; the permission asked for is while-in-use and the manifest test
  fails if a background location permission is ever added. The city list stays
  for anyone who would rather pick one, and a refused or unavailable position
  keeps the city that was already set.
- **Prayer alarms keep the right hour across a clock change.** The week of
  alarms handed to the system used to be worked out with today's UTC offset for
  every day; a week that crosses a daylight-saving change rang an hour out from
  the change onwards. Each day now uses its own offset, and so does the Fajr
  the prayer card counts down to after Isha.

## 0.2.1

- The release build opens. 0.2.0 shipped without `res/drawable/ic_notification`
  (the resource shrinker deleted it because only Dart names it), so
  flutter_local_notifications threw `invalid_icon` from `main()` before
  `runApp` and the app stayed on a launch window that never painted. The icon
  is kept now, and CI fails a release whose APK draws no frame.
- Startup no longer runs before the first frame: the app paints, then the
  platform work runs, each step guarded, so a service that fails costs its own
  feature and never the whole screen.
- New identity: cobalt #2857EC, accent orange #F06647, dark navy #1C1E25,
  cream #F3EFE6, Montserrat and Tajawal shipped with the app, the supplied
  icon at every Android density plus an adaptive icon, the Windows icon, and a
  cobalt launch screen with the mark centred.

## 0.1.0 - phase 1

- JOESPH shell: navy/gold identity, Cairo type, Arabic RTL and English LTR, light and dark themes.
- Adaptive navigation: bottom bar on Android, collapsible sidebar with keyboard shortcuts on Windows.
- Finance and budget: accounts with balances, income/expense/transfer transactions, categories, monthly and per-category budgets with 50/75/90/100% thresholds, dashboard, charts, month stepper, CSV export.
- Local SQLite storage behind repository interfaces; no network code.
- Splash and About carry the brand lines and the developer credit.
