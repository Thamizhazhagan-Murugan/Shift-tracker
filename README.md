# Shift Tracker

A native **Android** app (built with **Flutter**) to **punch in / punch out** of work and see how many hours you've clocked **biweekly**. All data is stored locally on your device — no account, no server.

## Features

Three tabs along the bottom:

**Track**
- **One-tap punch in / punch out**, with the button always in reach at the
  bottom of the screen. Hours are calculated from the punch-in and punch-out
  timestamps.
- **Live running clock** while you are clocked in.
- **Undo** for a few seconds after every punch, in case of a mis-tap.
- **Biweekly pay-period totals** against a **target** you set, with a progress
  bar split into Week 1 / Week 2 and the hours left or over.
- Navigate to **previous pay periods** with the arrows.
- **Shift history**: tap any shift to edit times, add a note or delete it.
- **Add shifts manually** (e.g. if you forgot to punch in).

**Calendar**
- A month grid where each worked day is **shaded by hours** and shows its total.
- Tap any day to see its shifts; edit them or add a shift to that day.

**Trends**
- A bar chart of hours worked, switchable between **Day / Week / Month**.
- Tap a bar to see the exact date/period and hours.
- Summary stats: this period, average per period, and total shown.

**Home-screen widget**
- A resizable Android widget to **clock in / out without opening the app**.
- Shows your current status (clocked in/out) and today's hours; the button
  turns green (Punch In) or red (Punch Out). Tapping it toggles your punch via a
  lightweight background handler; tapping elsewhere opens the app.
- Add it by long-pressing your home screen → **Widgets** → **Shift Tracker**.

**Settings**
- **Choose when your biweekly period starts** (pay-period anchor date).
- **Target hours per pay period** (default 80).
- **Optional time rounding** (5 / 6 / 15 min).
- **Tab transition**: Slide, Zoom or Fade.

## Design

The interface follows Apple's design conventions, built with Flutter's
Cupertino widgets: large collapsing titles, inset grouped lists, bottom sheets
with wheel pickers, and system colors that follow the phone's light or dark
setting. Buttons respond on press, and motion is reduced when the system asks
for it.

**Liquid Glass.** The floating tab bar, the settings button and the undo
message are Liquid Glass, drawn by the
[`liquid_glass_renderer`](https://pub.dev/packages/liquid_glass_renderer)
package: they bend and blur the content scrolling beneath them, glow under a
finger and stretch when pressed. Glass is used only on these floating controls,
never on content, and all three share one layer so the screen is sampled once
per frame.

- The package is a prerelease and needs **Flutter 3.47** with the **Impeller**
  renderer and the **Flutter GPU** API, both switched on in
  `AndroidManifest.xml`. On a phone that cannot run them, the controls fall
  back to plain frosted glass without the light-bending edge.
- With Increase Contrast on, the glass becomes solid bordered surfaces.

## Project structure

```
lib/
  main.dart                  App entry + theme
  models/
    shift.dart               Shift data model
    settings.dart            Pay-period anchor, rounding, target hours
  services/
    repository.dart          Local persistence (shared_preferences)
    widget_service.dart      Home-screen widget bridge
  theme/
    app_theme.dart           System colors and shared sizes
  utils/
    time_utils.dart          Pay-period math, per-shift hours, aggregation
    period_summary.dart      Pay-period totals against the target
    punch.dart               Punch in / out / undo as pure list functions
    trends.dart              Day / week / month chart buckets and stats
    calendar_grid.dart       Month grid cells
    format.dart              Date/time formatting helpers
  screens/
    root_screen.dart         Shell: owns state, tab bar and undo message
    track_tab.dart           Track tab (status, period summary, shift list)
    calendar_tab.dart        Month calendar shaded by hours
    trends_tab.dart          Day/week/month bar chart
    settings_sheet.dart      Settings bottom sheet
    shift_edit_sheet.dart    Add/edit/delete shift bottom sheet
  widgets/
    app_nav_bar.dart         Large-title navigation bar, icon button
    group_card.dart          Grouped surface, row divider, section header
    shift_list.dart          Grouped list of shifts
    month_grid.dart          Month grid
    hours_bar_chart.dart     Bar chart
    pressable.dart           Press feedback
    sheet_scaffold.dart      Shared bottom-sheet chrome
    undo_toast.dart          Undo message
    glass.dart               Liquid Glass layer, surface and icon button
    glass_tab_bar.dart       Floating glass tab bar
    tab_transition.dart      Animated switch between tabs (slide, zoom or fade)
    entrance.dart            One part of the launch animation
    directional_switcher.dart  Slide-and-fade for periods and months
test/
  time_utils_test.dart       Hours, pay-period and aggregation
  period_summary_test.dart   Target progress
  punch_test.dart            Punch in / out / undo
  trends_test.dart           Chart buckets, stats and month grid
  format_settings_test.dart  Formatting and settings storage
  widget_test.dart           Punch, undo, settings and tab flows
```

## Download the APK from GitHub Actions (no setup needed)

Every push to this branch builds the app automatically. To get the APK:

1. Go to the **Actions** tab of this repo on GitHub.
2. Open the latest **Build Android APK** run (green checkmark).
3. Scroll to **Artifacts** and download **shift-tracker-apk**.
4. Unzip it, transfer `app-release.apk` to your Android phone, and tap to install
   (enable "Install unknown apps" for your browser/file manager first).

> Note: the APK is signed with Flutter's debug key, which is fine for installing
> on your own phone. Publishing to the Play Store would need a real signing key.

You can also trigger a build manually: **Actions → Build Android APK → Run workflow**.

## Build it yourself

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) installed.

```bash
flutter pub get

# Run on a connected Android device or emulator:
flutter run

# Or build a release APK to sideload onto your Android phone:
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
```

To install the APK on your phone, enable "Install unknown apps" for your file
manager/browser, transfer `app-release.apk`, and tap it.

## Tests & analysis

```bash
flutter analyze   # static analysis — clean
flutter test      # unit + widget tests
```

## First-time setup

Open **⚙️ Settings** and set your **Pay period start date** — pick the start date of any of your real biweekly pay periods (the app counts 14-day periods forward and backward from there). Optionally choose a rounding increment.

## Notes

- Data lives in on-device storage (`shared_preferences`). Uninstalling the app or clearing its data will erase it.
- Hours are computed per shift and rounded according to your Settings choice.
