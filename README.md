# PopUp

Temporary spaces and equipment for entrepreneurs in Algeria.

## Sprint 3

Start with the [team plan and API](docs/sprint-3.md), [Figma screen map](docs/screens.md) and [board](https://github.com/users/mohamedeghboudj/projects/5/views/7). Use your own guide for the three parts of the handoff.

- [Mohamed, API and integration](docs/sprint%20three/mohamed-api.md)
- [Wissal, booking and offline history](docs/sprint%20three/wissal-bookings.md)
- [Aymen, identity and navigation](docs/sprint%20three/aymen-account.md)

Install server dependencies in a virtual environment with `python -m pip install -r backend/requirements.txt`. Only the server operator needs cloud access. The team can run Flutter tests and use the local emulator without a production login.

## Run the baseline

Install Flutter **3.47.9** (Dart **3.13.7**), the Android SDK and a compatible JDK (CI uses 17). Clone the repository, open this directory and run:

```sh
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
flutter run
```

The default demo still runs on one device. Choose a listing in Explore, enter dates and an activity, confirm a host decision, then open Requests. Both previous Android increments were accepted on a Galaxy S25. The new connected contracts are under test while the account shell and rental screens are being implemented.

## Verify a change

```sh
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

GitHub Actions runs formatting, static analysis and tests on PRs. A successful main build also produces an installable Android debug APK under Actions → Mobile → Artifacts. iOS builds require macOS and Xcode. Commit pubspec.lock with dependency changes. Do not commit SDK paths, build outputs, signing keys or service account credentials.

See [delivery, architecture and team ownership](docs/delivery.md) and the [Figma prototype](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9).
