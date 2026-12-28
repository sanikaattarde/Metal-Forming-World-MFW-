# MFW app

The Flutter app for Android and iOS (WS-B, `TASK_OWNERSHIP_MATRIX.md`). The identifiers are placeholders until MFW confirms the app name and store identifiers (OQ-42), so do not publish a build.

## What is here

| Folder | Holds |
|---|---|
| `lib/contracts/` | The shared contracts of `API_AND_MODULE_CONTRACTS.md` (MOD-00) |
| `lib/app/` | The app root and the theme on MFW's website colours and fonts (`DESIGN_TOKENS.md`) |
| `lib/core/` | Configuration, the HTTPS client, the mapping of errors to failures, and `JsonFile` (`storage/json_file.dart`), which keeps the app's small JSON files |
| `lib/features/` | One folder for each feature module, for example `news/` and `account/` (MOD-03, MOD-04) |
| `test/` | Unit and widget tests, the fakes of the contracts and the synthetic fixtures (`TEST_DATA_AND_FIXTURES.md`) |
| `tool/` | Development scripts, not part of the app |

## Set-up

1. Install Flutter 3.47.9 with Dart 3.13.7, as pinned in `pubspec.yaml` (DEP-35, DEP-36). A later 3.47 patch release is allowed, and 3.48 needs a deliberate change to `pubspec.yaml`.
2. For iOS, install Xcode on a Mac. For Android, install the Android SDK (DEP-37). `flutter doctor` says what is missing.
3. From this folder, get the locked packages:

   ```bash
   flutter pub get --enforce-lockfile
   ```

## Checks before a pull request

The pull-request workflow (`.github/workflows/pr.yml`, QG-01 to QG-04) runs these from this folder, and they must pass on your machine first:

```bash
dart format --output=none --set-exit-if-changed lib test tool integration_test
```

The workflow formats the whole folder. On a Mac, `flutter pub get` puts other packages' files in `build/`, so name the folders as above.

```bash
flutter analyze
```

```bash
flutter test
```

The workflow also builds a debug Android APK (QG-05) and an iOS build without code signing (QG-06).

The drawing tests (goldens) are skipped unless `--dart-define=MFW_GOLDENS=true` is given, because text is drawn differently on another machine. Each such test says how to run and redraw it.

Widget tests run on a 390 by 844 point phone unless a test sets another size (`test/flutter_test_config.dart`), because the framework's default of 800 by 600 is wide enough for the tablet layouts.

## Running the app

```bash
flutter run
```

It runs on a simulator, an emulator or a test phone. With no settings file it talks to the backend's local emulators, which must be running ([backend/README.md](../backend/README.md), "Running it all locally"); without them, the news still loads from the website and sign-in fails.

## Android release signing

The bundle for Google Play is signed with an upload key that MFW holds in its own storage (AND-04, `CI_CD_AND_QUALITY_GATES.md` section 6). The key and its passwords never go into the repository, a chat or an email. With Play App Signing, Google keeps the key that readers' phones check, so a lost upload key can be reset by the account's owner.

1. **Once, by the person who holds the key for MFW.** `keytool` asks for the passwords; type them there and keep them in MFW's password manager.

   ```bash
   keytool -genkeypair -keystore mfw-upload.jks -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000
   ```

2. **Beside the key,** a file `key.properties`:

   ```properties
   storeFile=mfw-upload.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```

3. **To build,** name that file, so it can stay in MFW's storage. Without the variable the build looks for `android/key.properties`, which Git ignores.

   ```bash
   MFW_ANDROID_KEY_PROPERTIES=/path/to/key.properties flutter build appbundle --release --dart-define-from-file=../config/prod.env
   ```

4. **Check the signature** against the key's own SHA-256 (`keytool -list -v -keystore mfw-upload.jks`):

   ```bash
   keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
   ```

The bundle build stops, and lists every reason, when there is no upload key, when `MFW_ENV` is not `prod`, or when a setting is missing that a `prod` build stops at start-up without. A release APK with no upload key is signed with the debug keys, so `flutter run --release` works on a developer's machine; Google Play refuses such a file.

### No folder path of the build computer (DEF-07)

Flutter compiles the full path of one file it generates, `.dart_tool/flutter_build/dart_plugin_registrant.dart`, into the app, and with it the user name of whoever builds. A release build gives that file the address `package:mfw_registrant/dart_plugin_registrant.dart` instead (`tool/registrant_address.dart`, which the Android and iOS builds run by themselves), so any computer and any folder will do. The bundle also leaves out the list of resource file paths that Android's tools put in it. The bundle build then reads every file of the bundle, and deletes the bundle and stops if one still holds the computer's home folder. Crash reports keep their readable Dart stack traces: nothing is obfuscated, and no symbol file has to be kept for them. After a Flutter update, build a bundle once to see that this still holds.

## iOS release archive

Google's libraries for iOS are compiled on the build computer and would hold its folder path too. The first setting shortens it:

```bash
FLUTTER_XCODE_OTHER_CFLAGS='$(inherited) -fmacro-prefix-map=$(HOME)/=' flutter build ipa --release --dart-define-from-file=../config/prod.env
```

An archive of the `prod` environment stops with an error when its code still holds the home folder (`ios/scripts/check_build_paths.sh`). Signing for the App Store waits for MFW's Apple account (IOS-03).

## Configuration

The app's non-secret settings (CFG-03, CFG-04, CFG-07 and CFG-08 of `DEPLOYMENT_PLAN.md` section 5.2) come from build-time defines, read by `AppConfig` in `lib/core/config/app_config.dart` (MOD01-P2-T04). Keep one file for each environment in `../config/`, made from `config.example.env`: for example `local.env`, `test.env` and `prod.env`. Git ignores every file there except the example.

```bash
flutter run --dart-define-from-file=../config/local.env
```

- `MFW_ENV` in the file picks the environment: `local`, `test` or `prod` (DEC-023). It is `local` when not set, except in a profile or release build, which stops at start-up unless it is set.
- A value that is empty or still `replace-me` counts as not set. ENV-LOCAL and ENV-TEST run with nothing set, and the news screens then say that news is not available.
- A `prod` build stops at start-up with `AppConfigException` if the WordPress site, its categories or either policy address is not set, or if any address is not HTTPS. The store links may stay unset until the apps are listed (OQ-15).
- A signed build must read the configuration before signing, so that a build that would stop at start-up never ships (T-12.2, review of pull request #64). The Android bundle does (Android release signing, above). The iOS archive does not yet.
- Switching environment needs no code change. The Android and iOS flavours (a separate app identifier for each environment) wait for the identifiers (OQ-42) and the cloud projects (DEC-023, OQ-40).

Flutter 3.47.9 reads this `.env` format, comments included (checked on 9 November 2026). Never put a secret in these files: anything passed at build time can be read from the app.

### Firebase (CFG-01)

`FirebaseSettings` in `lib/core/config/firebase_settings.dart` reads the Firebase project from the same file: `CFG_01_BACKEND_PROJECT_ID` and the public app identifiers `FIREBASE_*` (MOD03-P2-T03). `runMfwApp` starts Firebase with them before the first frame (`lib/app/firebase_bootstrap.dart`).

- **ENV-LOCAL with no project set** runs against the backend's emulators (`npm test` style: `firebase emulators:start` in `backend/`) under the demo project `demo-mfw`, at `MFW_EMULATOR_HOST`, by default 10.0.2.2 on the Android emulator and 127.0.0.1 on iOS.
- **ENV-TEST and ENV-PROD** must set the project, the sender ID and both platforms' API key and app ID, or the app stops at start-up with `AppConfigException`. A `demo-` project or an emulator host is refused there.
- **A phone on the emulators:** SEC-CHK-01 keeps cleartext off with no exception (`test/core/network/cleartext_config_test.dart`), but iOS allows plain HTTP to an IP address, so an iPhone reaches the emulators with `MFW_EMULATOR_HOST` set to the Mac's network address and the emulators started on `0.0.0.0`. The Firebase Apple SDK will not send the sign-in token over plain HTTP to such an address, so on an iPhone the server calls go through `EmulatorBackendCalls`, which speaks the callable protocol itself (ENV-LOCAL only; tried on an iPhone 17 on 12 November 2026). Android has not been tried this way.
- **Google Sign-In (MOD03-P3-T02, PROVISIONAL: DEC-006, C-04).** `PluginGoogleAccounts` uses the `google_sign_in` plugin (DEP-46) with MFW's OAuth clients from `CFG_09_GOOGLE_IOS_CLIENT_ID` and `CFG_09_GOOGLE_WEB_CLIENT_ID`. The Google button shows only when the platform's client is set, so no build offers a sign-in that cannot work. iOS also needs the reversed iOS client ID as a URL scheme in `ios/Runner/Info.plist`, added once MFW's client exists. On the emulators (ENV-LOCAL) the button asks for a test address and whether Google verified it, and signs in with the Auth emulator's unsigned test token, as the linking spike did (G21).
- **Notifications (MOD-11).** `lib/features/notifications/` holds SCR-A-20 and SCR-A-21 under Settings, at `/settings/notifications`, open to visitors (GS-Q46). The device subscribes to one push topic per chosen category, named by the category identifier as the backend sends (TD-13, PROPOSED), and to nothing else. A signed-in reader's choices are the account's records (OP-09) and follow the reader to another device. Until the reader has full access they are held in the same file on the device, because the rules accept a record only for an account whose profile is saved (T25); a visitor's stay in `notification_choices.json` in the app's private folder. A tapped notification opens its issue or post through the router's guard. When a session ends, by sign-out or account deletion, the device ends each subscription, unregisters from push and forgets a visitor's choices (OQ-55 working position, MOD11-P2-T04); the account's records come back at the next sign-in. Push is not set up in MFW's accounts (MOD11-P2-T01): iOS needs the push credential (CFG-10), the Push Notifications capability and the remote-notification background mode before a topic can be subscribed, so no notification has reached a real device yet.
- **Crash reports (MOD02-P2-T01).** `lib/core/monitoring/crash_reporter.dart`: `CrashReporter` over a `CrashSink` port that has no way to name a reader (NFR-OBS-001, DATA-014). Every report is redacted with the logger's rules. It is off unless `CFG_11_CRASH_REPORTING_ENABLED=true`, and then `runMfwApp` sends uncaught Flutter and platform errors to it as fatal. Reports go to Firebase Crashlytics through `lib/core/monitoring/crashlytics_sink.dart` (DEP-104). The SDK's own collection starts off in the Android manifest and the iOS Info.plist, and `runMfwApp` switches it on only when CFG-11 is true, so with the switch off not even a platform crash leaves the device. On iOS, Firebase lists a crash only once it has the build's symbol files, so the last build phase of the Runner target, `ios/scripts/upload_crash_symbols.sh`, uploads them for each profile or release device build with CFG-11 true. Such a build needs a connection, and stops with an error if the upload fails. Other builds, CI included, upload nothing.
- **Usage events (MOD02-P2-T02).** `lib/core/monitoring/usage_events.dart` records only events on `approvedUsageEvents`, which is empty until MFW answers OQ-23, so nothing is recorded in any build, whatever `CFG_11_USAGE_EVENTS_ENABLED` says. A parameter that would name a reader, an issue, a post or a page is refused even if a list ever names it (NFR-PRIV-003, PAC-09). No analytics service is connected (DEC-028). `CFG_11_*` must be `true`, `false` or unset; any other value stops the app at start-up.
- The Firebase plugins have no implementation in `flutter test`. The account logic is tested through its ports (`lib/features/account/domain/`) with fakes; the adapters are compiled and analysed only.
