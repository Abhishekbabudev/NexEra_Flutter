# NexEra Flutter refactor

The active app is in `D:\Project\NexEra_Flutter\NexEra`. Run Flutter commands from that folder. The outer Git repository already showed the entire `NexEra/` folder as untracked before the work. No files were staged or committed. The nested checkout was left alone.

## Verification

| Check | Original app | Refactored app |
| --- | --- | --- |
| `flutter doctor -v` | Flutter 3.50.1, Dart 3.14.0, Android SDK 37.0.0. Visual Studio missing for Windows desktop. | Same. Only Windows, Chrome and Edge appeared as devices. |
| `flutter pub get` | Passed | Passed. The lockfile hash is unchanged. Pub reported 15 newer versions outside current constraints. |
| `flutter analyze` | No issues | No issues after adding braces around a mounted check that formatting split across lines. |
| `flutter test` | 89 logic checks and 2 widget tests passed | 89 logic checks and 5 widget tests passed |
| `flutter build apk --debug` | Failed in Kotlin incremental compilation | Same failure with default options. Passed with the process-only Gradle option below. |

The Gradle trace showed a Kotlin source path in the Pub cache on C: and the Android project on D:. The affected tasks were in `flutter_timezone` and `shared_preferences_android`. The tested workaround adds `-Dorg.gradle.project.kotlin.incremental=false` to `GRADLE_OPTS` for the build. See the PowerShell example in [README.md](NexEra/README.md). No native build settings or machine-wide environment variables were changed.

[Debug APK](NexEra/build/app/outputs/flutter-apk/app-debug.apk) • Android application ID `com.nexera.app.v2` • version 1.0.3+4 • min SDK 24, target 36, compile 37. The existing exported APK has the same application ID and version. Use a separate test device or emulator with disposable data. Do not uninstall a copy containing existing task data to work around a signing conflict.

### Visual and functional checks

Before moving the screens, I rendered six states for each Flutter target platform setting with the bundled fonts, fixed time and synthetic data. All 12 post-refactor image comparisons matched exactly. The states covered empty Today, saved task, completed Today, analytics, scheduled reminders and one-time reminder validation. The temporary comparison images are in the ignored `.dart_tool/nexera_parity/` directory. The permanent tests run without those images.

The new widget tests exercise required fields, task creation, editing and completion, rebuilding the repository over an in-memory store, all-task and single-task analytics, routing to reminders, a stored daily reminder, switching to one-time mode, and returning to Today. They check navigation and simulated insets at 320×568, 360×800, 390×844, 844×390 and 768×1024. The screens retain SafeArea, bottom inset handling, scroll views and keyboard dismissal behavior. Long labels, large accessibility fonts and multi-digit streaks in fixed-width rows still merit device checks.

No mobile device or emulator was available. Widget tests do not verify OS permissions, real preference storage across app restarts, scheduled delivery, notification taps from the OS, keyboard behavior on hardware or native rendering. iOS was neither built nor run.

## Final layout

The tree groups files within a folder on one line where convenient. Native internals, local signing files and generated caches are omitted.

```text
NexEra/
├── .github/workflows/build.yml
├── .vscode/
├── .gitignore, analysis_options.yaml, pubspec.yaml, pubspec.lock, README.md
├── android/
├── ios/
├── assets/fonts/
│   └── Roboto-Regular.ttf, Roboto-Medium.ttf, Roboto-Bold.ttf, OFL.txt
├── lib/
│   ├── main.dart, app.dart
│   ├── core/
│   │   ├── analytics_stats.dart, motivation.dart, nx_date.dart, nx_text.dart, svg_path.dart
│   │   └── theme/
│   │       ├── app_colors.dart, app_typography.dart, app_theme.dart
│   │       └── app_buttons.dart, app_inputs.dart, app_styles.dart
│   ├── screens/
│   │   ├── navigation.dart
│   │   ├── main/main_screen.dart, main_styles.dart
│   │   ├── analytics/analytics_screen.dart, analytics_styles.dart
│   │   ├── reminders/reminder_screen.dart, reminder_styles.dart
│   │   └── tasks/task_manage_screen.dart, task_manage_styles.dart
│   ├── charts/
│   │   └── mp_chart_math.dart, mp_donut_chart.dart, mp_line_chart.dart
│   ├── data/
│   │   └── key_value_store.dart, prefs_store.dart, task_repository.dart
│   ├── models/
│   │   └── reminder.dart, task.dart
│   ├── services/
│   │   └── app_services.dart, notification_service.dart
│   └── widgets/
│       ├── bottom_nav_bar.dart, circular_progress.dart, nx_card.dart, nx_dialogs.dart
│       └── nx_error_bubble.dart, nx_icon.dart, nx_icon_button.dart, nx_toast.dart
├── test/
│   └── app_flow_test.dart, logic_test.dart, widget_test.dart
├── build/app/outputs/flutter-apk/app-debug.apk
├── nexera-android-apk.apk
└── NexEra_Flutter/   (separate Git checkout)
```

## Files changed and why

- Moved the four screens into the folders shown above. Each matching `*_styles.dart` holds its text styles, visual dimensions, padding and state-dependent decorations. The Dart widget trees, routing decisions and event handling stay in the screens. Updated imports in `navigation.dart` and `app.dart`.
- Moved `core/app_colors.dart` into `core/theme/`. Added `app_theme.dart` for the existing Material theme and system overlays, `app_typography.dart` for shared text roles, `app_buttons.dart` for actions and choices, `app_inputs.dart` for text fields and validation, and `app_styles.dart` for cards, navigation, dialogs and toast surfaces. Both platforms share these files. The existing `nx()` utility still controls line metrics.
- Updated all eight widget files to use the relocated palette or shared visual definitions. Updated `mp_line_chart.dart` and `mp_donut_chart.dart` for the palette and axis typography. Chart math and animations are unchanged.
- Updated the colour import in `test/widget_test.dart` and added `test/app_flow_test.dart`. Kept the original logic checks. Updated README paths, build guidance, application IDs and behavior notes.
- Added root APK exports to `.gitignore` and Kotlin caches to `android/.gitignore`. Verified ignore rules for the other caches and both signing paths. No signing files were staged or inspected for values.
- Preserved the public class names, repository keys, models, services, entry point, utilities, dependencies, lockfile, CI workflow, platform configuration, icons, fonts and license. No data was migrated. Code importing the old screen or colour paths must use the new paths.

## Cleanup decisions

- **Keep the nested checkout.** All 102 tracked paths had counterparts in the active project before the move. After normalizing line endings, 89 matched and 13 differed. The differences were README, pubspec, the Android app build script, manifest, launch background, donut painter, analytics stats, task model, Today, analytics and reminder screens, notification service and circular progress. It has its own Git history. Review those versions and history before considering removal.
- **Optional removal only with approval.** The exported `nexera-android-apk.apk` matched the generated release APK byte for byte. Keep the export if it is the retained release copy because generated outputs can be replaced. The exported APK's hash was unchanged after the build.
- No project copies or exported APKs were deleted. An untracked `stx.txt` was visible in the initial listing and absent in the final listing. I did not read, move or delete it.
- The CI workflow is under the app folder. If publishing the outer Git repository, review its location and working directory first. The workflow expects the app itself as the repository root.

## Platform review and remaining checks

**Android.** The APK contains notification, vibration, exact-alarm and boot permissions, all five notification icon densities and all three Roboto fonts. The manifest registers the scheduled, action and boot receivers. Dart requests notification access, tries exact alarms and falls back to inexact scheduling. On a test device, check allow and deny paths, scheduling with exact access on and off, daily and one-time reminders, reboot rescheduling, and notification taps from background and cold start.

**iOS.** Runner targets iOS 15.0 with bundle ID `com.nexera.app`. The installed Swift packages declare minimum versions of 13 for local notifications and shared preferences, and 11 for timezone. The app delegate sets the notification center delegate and registers plugins through the implicit engine. Dart requests alert, badge and sound access. The existing denied-permission dialog offers Open Settings, but the service only implements this action on Android. I preserved that behavior. The existing task edit handler also clears legacy category, note and task-specific reminder fields when saving. The separate scheduled-reminder list is independent. No edit was made to that logic.

### macOS and Xcode verification

From the active app folder on a Mac with Xcode and the pinned Flutter SDK, run

```sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter build ios --simulator
open ios/Runner.xcworkspace
flutter devices
```

Select the Runner scheme and an iPhone simulator in Xcode and run it. For a physical iPhone, select a development team in Signing & Capabilities and run from Xcode or use `flutter run -d <device-id>`. For the unsigned device build used by CI, run `flutter build ios --release --no-codesign`.

On both platforms, create a task, edit its icon and name, complete it, restart the app and verify the task and history. Check each tab and both analytics modes. Schedule daily and future one-time reminders, test permission denial and recovery, verify foreground and background delivery and tap routing, then cancel test reminders. Check rotation, keyboard insets, larger type and a small screen.
