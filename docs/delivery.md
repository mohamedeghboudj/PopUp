# Sprint delivery

## Sprint 3 is active

Use the [two-phone plan](sprint-3.md), [screen assignments](screens.md) and the three guides in [sprint three](sprint%20three/). The old guides linked below describe the delivered Sprint 2 build only.

Sprint 2 closed on December 18 at `7d13843`. The product owner reported everything working on a Samsung Galaxy S25 SM-S931B with One UI 9.0 and Android 17. The report covers the overall walkthrough. Separate notification receipts were not supplied. See [#15](https://github.com/mohamedeghboudj/PopUp/issues/15) and [#16](https://github.com/mohamedeghboudj/PopUp/issues/16) for device acceptance and earlier CI and emulator evidence.

Sprint 1 was accepted on December 10 on a Samsung Galaxy S25 SM-S931B, One UI 9.0, Android 17. The product owner reported that everything worked perfectly. The merge commit was `d7faa4b`. [Acceptance and APK](https://github.com/mohamedeghboudj/PopUp/issues/4)

## The December 12 submission

A renter can reopen PopUp after a restart and see the same quote and host decision. Explore obtains two public listings through a small API. The shell and renter status surface work in English and Arabic. A real pilot notice opens Requests. The app remains usable when the network is unavailable or notifications are declined. We use the existing two-role demo on one Android device.

| Course requirement | Owner | Pass at the demonstration |
| --- | --- | --- |
| Cubit | Wissal | The renter and host see the same committed state. Loading, success and failed writes are distinguishable. |
| Local database | Wissal | SQLite retains the original listing, dates, activity, quoted rate and decision after force-stop and relaunch. Duplicate submits and terminal decisions are rejected. |
| Minimal localization | Aymen | Switch Android between English and Arabic. The tab labels and renter status/empty surface change language and direction. Show an RTL screenshot. |
| Partial backend | Mohamed | A phone calls GET /v1/listings through a laptop API. Change a server-side listing rate, reload, then interrupt the API and show recovery. |
| Minimal external services | Mohamed | The API obtains the two synthetic listings from Cloud Firestore. Compare the cloud document, endpoint and phone. Use the emulator for development. The included JSON fixture is an independent test double. |
| Minimal FCM | Aymen | A console notification reaches the test phone. Show foreground feedback and open Requests from a background/cold notification. Capture evidence without the registration token. |

[Team board](https://github.com/users/mohamedeghboudj/projects/5/views/6) | [Mohamed's guide](sprint%20two/mohamed-catalog.md) | [Wissal's guide](sprint%20two/wissal-persistence.md) | [Aymen's guide](sprint%20two/aymen-language-push.md)

## Sequence and shared boundaries

- **Dec 10** — review the setup PR, branch by issue, run the fixture API and tests, register the Firebase project. Mohamed builds #13 from the catalogue contract, Wissal builds #14 from the store contract, and Aymen uses ARBs and synthetic messages for #15. Aymen owns messaging and the navigation shell; Wissal owns root persistence injection. Keep those edits in separate hunks and merge the setup first.
- **Dec 11** — integrate the three slices through small PRs. Capture physical-device persistence, API data, screenshots and a real notification. Rehearse the offline and permission-denied cases. A team member other than the last pusher reviews each PR.
- **Dec 12** — freeze the merged revision, run analysis, unit/widget tests and both Android integration paths, build the main APK and collect the six pieces of evidence in #16. The course calls this its first submission. It is the team's second increment. The demonstration and Cubit/BLoC challenge fall in the Dec 12–18 window.

Screens dispatch commands. Cubits own state and invoke injected repositories. SQLite stores local rental snapshots; the backend returns only public catalogue fields. Flutter does not connect to the remote database. Notification handling selects an existing tab and cannot modify bookings. The root owns dependencies; constructor injection and BlocProvider suffice for this increment. Use typed failure reasons, real asynchronous loading, disabled repeat submission and confirmation for terminal actions. Put shared configuration and services under `lib/core`, feature data, logic and presentation under `lib/features`, and ARBs under `lib/l10n`. The original marketplace import re-exports the relocated types so feature work can proceed independently.

## Local and Firebase setup

1. In the Flutter repo, run `flutter pub get --enforce-lockfile`, `flutter gen-l10n`, `flutter analyze`, and `flutter test`. Python 3 runs `python -m unittest discover -s backend` and `python backend/serve.py` with no Python packages. In a second terminal visit `http://127.0.0.1:8787/v1/listings`. For USB debugging, run `adb reverse tcp:8787 tcp:8787`. The Android debug network policy allows loopback HTTP. Use HTTPS outside the local demo. The fixture endpoint and translated tab labels ship with setup; integration into Explore, durable writes, translated status content and push receipt are feature acceptance items.
2. Firebase project `popup-ensia-rentals` is active. Android app `dz.ensia.popup` is registered and its client configuration is in the Android app module. The default Standard database is in Madrid, with deny-all mobile client rules deployed. The backend uses server-side IAM.
3. For local Firestore development install the Firebase CLI and a compatible JDK, then run `firebase emulators:start --only firestore --project demo-popup` at the repo root. Point the **backend** SDK to `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080` and project `demo-popup`. For the live read use server-side Application Default Credentials with only the Firestore read permissions needed for the demo. Clear the emulator host before the live check. Seed the two public documents through an authorized operator. The local rules file denies all client access; in a real project publish the reviewed rules to the explicitly selected project. [Emulator connection](https://firebase.google.com/docs/emulator-suite/connect_firestore).
4. Aymen implements notification handling using the registered Android client and PilotMessagingService. Test on a Play-services Android device, using the console's **Send test message**. Use `screen=requests`; the device's private test token belongs only in the console. Capture the UI outcome. There is no account screen or automatic notification sender in this submission. [FCM on Flutter](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages).

The APK and the backend can run on a phone and a USB-connected laptop for the review. This path requires no paid deployment, Render service, Supabase account, Cloud Functions or Cloud Storage. Daily Firestore quotas apply to the free database. Live FCM needs internet even when the API uses USB.

## Course guidance and final backlog

| Presentation | Application to PopUp |
| --- | --- |
| *Releasing Sprint 1*, slides 1–24 | Calendar and six minimums. Explain a concrete Cubit command, emitted state and observing widget in the demonstration. Event-based Bloc is a comparison. |
| Slides 25–55 | Start from a use case, structure by feature, keep data access behind repos, and validate again at the repository. The slides discourage void/bare-boolean command outcomes. Use an explicit reason so the UI can recover. |
| Slides 56–98 | Generated ARBs, RTL, reusable confirmations, real progress buttons and actionable feedback. Match existing Figma screens and system safe areas. |
| Slides 99–114 | Background scheduling and pagination are techniques for a demonstrated need. A read-only catalogue of two items does not warrant polling or pagination. |
| *External Services*, slides 1–57 | Service injection, background work and a backend boundary. The deck explicitly rejects direct remote database access for the final version (slides 55–57). Keep relational rental data local and serve the small cloud catalogue through an API. |
| Slides 58–94 | Storage, Firestore, security and repository examples. Treat one-file examples, permissive demo rules and sample credentials as teaching examples. Private data, uploads and background retries need separate design before the pilot. |
| Slides 95–139 | Distinguish device token/topic, foreground handling, notification taps and a trusted sender. One generic console send suffices for this review. Evaluate targeted transactional push when accounts exist. |

**Final submission January 8, 2027.** Sprint 3 runs December 13–26 and delivers the hosted two-phone rental, with an early connectivity check on December 17. Sprint 4 runs December 27–January 8 and delivers moderation, offline draft sync, transactional notifications, consent-based measurement and a signed pilot. The final demonstration is in week 15. The Sprint 2 USB submission and six acceptance checks remain scheduled for December 12. [Decisions, owners and backlog](roadmap.md)

## Run the catalogue on your laptop and phone

The server binds to 127.0.0.1:8787. It serves `GET /v1/listings`. For a fixture run, open a terminal in the Flutter checkout and run `python backend/serve.py`. Leave this terminal open. For a Firestore-backed run, prepare an isolated Python environment in PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\python -m pip install -r backend/requirements.txt
```

Choose the source before starting the server. For an emulator, run `firebase emulators:start --only firestore --project demo-popup` in another terminal and set `$env:FIRESTORE_EMULATOR_HOST='127.0.0.1:8080'` and `$catalogProject='demo-popup'` in the server terminal. For the live database, remove the emulator setting with `Remove-Item Env:FIRESTORE_EMULATOR_HOST -ErrorAction SilentlyContinue`, set `$catalogProject='popup-ensia-rentals'` and authenticate on the laptop with `gcloud auth application-default login`. The operator seeding the database requires document create access. An account running the API needs only read access. Firebase CLI login manages the Firebase project; the Python SDK uses Application Default Credentials.

```powershell
.\.venv\Scripts\python backend/seed_catalog.py --project $catalogProject
.\.venv\Scripts\python backend/serve.py --firestore-project $catalogProject
```

Seeding creates missing rows and preserves existing rates. To inspect the public output, run `Invoke-RestMethod http://127.0.0.1:8787/v1/listings | ConvertTo-Json -Depth 4`. Connect the Android device by USB with debugging enabled. Run `adb reverse tcp:8787 tcp:8787` and then `flutter run --dart-define=POPUP_API_BASE_URL=http://127.0.0.1:8787`. A successful load shows **Refresh listings**. A failed load shows **Retry** and explicitly labels the bundled examples. From an unconfigured build Explore always opens with the offline catalogue.

For the changed-price device test, temporarily set `publicListings/cafe.dailyDzd` to the integer 6500 in your test source. Run the following against the attached Android target. Restore the original value after the test. A fresh seed deliberately leaves existing values alone.

```sh
flutter test integration_test/catalog_api_test.dart -d DEVICE_ID --dart-define=POPUP_API_BASE_URL=http://127.0.0.1:8787 --dart-define=POPUP_EXPECT_CAFE_DZD=6500
```

Run the rental journey separately with `flutter test integration_test/rental_flow_test.dart -d DEVICE_ID`. The CI artifact uses the default offline configuration. Build the connected-demo APK with `flutter build apk --debug --dart-define=POPUP_API_BASE_URL=http://127.0.0.1:8787`. Once #15 merges, include `--dart-define=POPUP_ENABLE_FCM=true` for the push demonstration. Stop the laptop server with Ctrl+C when finished.
