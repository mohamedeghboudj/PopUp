# PopUp

Temporary spaces and equipment for entrepreneurs in Algeria.

## Run the baseline

Install Flutter **3.47.9** (Dart **3.13.7**), the Android SDK and a compatible JDK (CI uses 17). Clone the repository, open this directory and run:

```sh
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
flutter run
```

Choose a listing in Explore, request one day, switch to Host, accept or decline, then open Requests. The three tabs share one in-memory Cubit. Restart the process to reset the demo. No credentials or network connection are required at runtime.

## Verify a change

```sh
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

GitHub Actions runs formatting, static analysis and tests on PRs. A successful main build also produces an installable Android debug APK under Actions → Mobile → Artifacts. iOS builds require macOS and Xcode. Commit pubspec.lock with dependency changes. Do not commit SDK paths, build outputs, signing keys or service account credentials.

See [delivery, architecture and team ownership](docs/delivery.md) and the [Figma prototype](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9).
