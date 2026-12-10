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

Choose a listing in Explore, enter dates and an activity, confirm a host decision, then open Requests. Sprint 1 was accepted on a Galaxy S25. The Sprint 2 setup adds generated English/Arabic navigation labels, a loopback catalogue API and the data interfaces for the three feature branches. Request persistence and live Firebase delivery are tracked on the [Sprint 2 board](https://github.com/users/mohamedeghboudj/projects/5/views/6).

## Verify a change

```sh
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

GitHub Actions runs formatting, static analysis and tests on PRs. A successful main build also produces an installable Android debug APK under Actions → Mobile → Artifacts. iOS builds require macOS and Xcode. Commit pubspec.lock with dependency changes. Do not commit SDK paths, build outputs, signing keys or service account credentials.

See [delivery, architecture and team ownership](docs/delivery.md) and the [Figma prototype](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9).
