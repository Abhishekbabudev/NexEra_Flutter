# Nexera (Flutter)

Daily task tracker with reminders and analytics, converted from the native
Android (Java/XML) app to a single Flutter codebase for **Android and iOS**.
Android application ID `com.nexera.app.v2`. iOS bundle ID `com.nexera.app`.

Pinned toolchain: **Flutter 3.50.1** (stable), Dart 3.13+.

## Getting the two builds

### Option A - GitHub Actions (no local setup)

1. Push this folder to a GitHub repository.
2. Open **Actions → Build Nexera → Run workflow** (it also runs on every push).
3. When it finishes, download the artifacts:
   * `nexera-android-apk` → `app-release.apk` (Android phones)
   * `nexera-ios-unsigned` → `nexera-ios-unsigned.ipa` (iPhones, see below)

### Option B - locally

```bash
flutter pub get

# Android APK  ->  build/app/outputs/flutter-apk/app-release.apk
flutter build apk --release

# iOS (macOS + Xcode + CocoaPods only)
flutter build ios --release --no-codesign      # unsigned .app
# or, with an Apple Developer team configured in Xcode (ios/Runner.xcworkspace):
flutter build ipa --release                     # signed .ipa
```

Run `flutter analyze` and `flutter test` from the directory containing `pubspec.yaml`.
The standalone logic suite also runs with `dart run test/logic_test.dart`.

On Windows, Kotlin incremental compilation can fail when the Android project
and the Pub cache are on different drives. If the build reports that it could
not close incremental caches and the Gradle trace mentions different roots,
use this PowerShell workaround for a single build.

```powershell
$previousOptions = $env:GRADLE_OPTS
try {
  $env:GRADLE_OPTS += ' -Dorg.gradle.project.kotlin.incremental=false'
  & 'C:\src\flutter\bin\flutter.bat' build apk --debug
} finally {
  $env:GRADLE_OPTS = $previousOptions
}
```

### About iOS

iPhones do not use `.apk` files. iOS apps are `.ipa` files, and Apple only
lets a *signed* app run on a device. The unsigned `.ipa` from the workflow
must be signed before it installs:

* **Testing on your own iPhone:** sideload it with Sideloadly or AltStore (a free
  Apple ID works; apps expire after 7 days), or open `ios/Runner.xcworkspace` in
  Xcode, pick your team under *Signing & Capabilities*, and run on the device.
* **Distribution:** an Apple Developer Program account (paid) is required for
  TestFlight / the App Store (`flutter build ipa`).

Check the release signing configuration in `android/app/build.gradle.kts` before distribution.
Keep local signing files outside version control.

## What changed from the Android project

| Android | Flutter |
|---|---|
| `res/layout/*.xml` (7 layouts) | Widgets in `lib/screens/<feature>/*_screen.dart` and `lib/widgets/` |
| `res/drawable/ic_*.xml` vector icons | Same path data drawn with `Path` (`lib/widgets/nx_icon.dart`) |
| `res/drawable/bg_*.xml`, `colors.xml`, `dimens.xml` | `lib/core/theme/` and per-screen `*_styles.dart` files |
| `Activity` + `RecyclerView` adapters | Screens + lists, same navigation stack |
| `CircularProgressView` | `lib/widgets/circular_progress.dart` |
| MPAndroidChart | `lib/charts/` (same layout and axis maths) |
| SharedPreferences + Gson | `shared_preferences`, same keys and JSON shape |
| `AlarmManager`, `ReminderReceiver`, `BootReceiver` | `flutter_local_notifications` (see `lib/services/notification_service.dart`) |
| `Toast`, `AlertDialog`, Time/DatePickerDialog | `NxToast`, `showNxConfirmDialog`, Material pickers |

All Java sources, XML layouts, Gradle build output, `.idea`/`.gradle` folders
and the unused Nunito font declaration were removed. `android/` and `ios/` are
the standard Flutter platform projects. The only XML left is what Android
itself requires (manifest, theme, splash colour).

### Behaviour notes

* **Font:** the old app declared Nunito but never applied it, so it rendered in the
  system font (Roboto). Roboto is bundled so Android and iOS look the same.
* **One-time reminders** disappear 30 minutes after they fire. The old app did
  this with a background alarm; now the list is cleaned whenever the app opens or
  resumes, which looks the same on screen.
* **Reminders** request notification access. On Android, the app requests exact
  alarm access if needed and falls back to inexact scheduling when unavailable.
  The plugin registers receivers for reboot and app updates.
* **Existing data:** Flutter cannot read the old app's native preferences file,
  so tasks/reminders from the Android app do not carry over automatically. The
  stored JSON format is unchanged, if you need to migrate them.
* **Hidden UI** that was `visibility="gone"` and never shown (categories, notes,
  reminder/repeat rows, period selectors, per-task bar chart) was not ported.
* **Charts** are not touch-interactive (the old charts allowed pinch/drag zoom).
* The donut uses fixed completed and missed colours. The All Tasks tab stays
  bold and Single Task stays regular. Some percentages truncate one point low
  because of float maths (53 % shows 52 %).
* Day and month names are English, matching the app's English-only text.
* The task-name / reminder-text validation message is shown as a small bubble
  under the field (Android used a floating `setError` popup).

## Project layout

```
lib/
  main.dart, app.dart          start-up, MaterialApp, notification tap routing
  core/                        dates, stats, text metrics, SVG path parser
    theme/                     colours, typography, buttons, inputs, shared styles
  models/                      Task, Reminder
  data/                        TaskRepository + key/value store
  services/                    notifications, service locator
  charts/                      line / donut chart painters and MPAndroidChart maths
  widgets/                     card, bottom nav, icons, toast, dialogs, ...
  screens/                     navigation.dart and feature folders
    main/, tasks/              Today and Add Task screens with matching style files
    analytics/, reminders/     Stats and Reminders screens with matching style files
test/                          logic checks, chart rendering and app navigation tests
android/  ios/                 platform projects
assets/fonts/                  Roboto Regular / Medium / Bold (OFL)
```
