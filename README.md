# XTR-M — Desktop-Style Launcher for Android

XTR-M turns an Android phone (optionally connected to a USB-C hub, keyboard and mouse) into a
desktop-style workspace. It is an offline-first Flutter app with floating draggable windows,
a taskbar, a start menu and a set of built-in productivity apps. **No root required.**

Current version: **1.0.14 (v1 beta14)**.

## Features

- **Desktop shell** — wallpaper picker, top status bar (RAM/CPU/battery/storage/network),
  draggable/resizable/minimizable/maximizable windows, taskbar, start menu with app search,
  and an AI Copilot shortcut.
- **Built-in apps**
  - **Browser** — WebView browser with tabs, bookmarks, reader mode and an optional ad-hiding filter.
  - **Docs / Sheets / Notes** — local documents, a 10×20 spreadsheet with sum, and quick notes.
  - **Calendar** — month navigation, tasks per day and a "Plan My Day" shortcut.
  - **Calculator** — expression parser with operator precedence (`+ - × ÷`, decimals, parentheses-free).
  - **Expense Tracker** — income/expense entries with daily and monthly totals.
  - **Focus Mode** — 25-minute countdown timer.
  - **KeyMapper UI** — profiles (FPS, Racing, Custom), key capture for physical/Bluetooth keyboards,
    and persisted custom mappings. It records mappings; it does not inject touch events into
    other apps (that would require root/privileged access).
  - **Email (local)** — sample inbox plus a compose form that saves messages to the local outbox.
  - **File Manager (sample)** — folder/file preview with search over sample entries.
  - **Games** — shortcut grid and Game Booster entry (shortcuts do not launch other installed apps).
  - **AI Copilot** — offline helper for "plan my day", "open notes" and "open browser".
  - **Settings** — Lite Mode, wallpaper, Resource Management and a manual test checklist.
- **Resource management** — configurable RAM/storage/CPU/battery thresholds, Battery Saver /
  Balanced / Performance profiles, automatic Lite Mode and oldest-window minimisation, plus a
  manual Game Booster that minimises XTR-M windows and clears image caches. Android does not allow
  the app to kill other apps; readings come from Android platform APIs via a `pocketdex/system`
  MethodChannel and show `N/A` when unavailable.
- **Persistence** — all user data is stored locally using Hive (`pocketdex_notes`, `resource_settings`).

## Project layout

```text
lib/
  main.dart                  app entry, theme, splash screen
  config.dart                optional GROQ_API_KEY dart-define (unused by default build)
  apps/                      built-in apps (browser, docs, calculator host, settings, ...)
  desktop/                   desktop shell, resource monitor and settings model
  windows/                   floating desktop window chrome
  utils/calculator.dart      calculator expression evaluator
android/                     Android project (Gradle, manifest, MainActivity, resources)
assets/icon/logo.png         launcher/splash/header logo
test/                        unit and widget tests
codemagic.yaml               optional Codemagic Android workflow
.github/workflows/build.yml  GitHub Actions analyze, test and release APK build
```

## Install

Download the `xtr-m-app-release` artifact from a successful
[Build XTR-M APK](https://github.com/xtrinmo/XTR-M/actions) run, unzip `app-release.apk`, allow
installation from the file manager/browser, and open it. The CI build is signed with the debug key,
so use a proper signing configuration (for example in Codemagic) before distributing it.

## Build and test

Requirements: Flutter stable (Dart 3.3+), Android SDK, JDK 17+ and network access to resolve packages.

```sh
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

The GitHub Actions workflow runs the same steps on every push to `main` and on manual dispatch.
The optional `codemagic.yaml` workflow regenerates missing Android scaffolding before building.

## Phone-only build

See [README_BUILD_NO_PC.md](README_BUILD_NO_PC.md) for a walkthrough of uploading the project to
GitHub from a phone and building the APK with Codemagic.

## Known limitations

- The browser's ad filter only hides common ad containers; it is not a full content blocker.
- Reader mode extracts page text only.
- Files, Games and Email apps are local/sample experiences; they are not wired to system file
  providers, installed-app launching or an email account.
- KeyMapper does not inject touches into games.
- Real-device verification (touch, window resizing, WebView, Bluetooth keyboard) is still a manual
  step; see the checklist in Settings → Test Mode.

## License

MIT — see [LICENSE](LICENSE).
