# Aymen Zahzouh | Language and notification entry

## The product you are building

A small business in Algiers can earn income from an unused café corner or an idle projector. An entrepreneur rents it for a few days to try an activity without signing a long lease or buying equipment. A useful outcome is a request with an understandable price, dates and host decision. The first pilot will involve 10–20 people. Day-to-day development uses two synthetic listings.

Walk through the accepted Android app before editing it. Explore opens a listing, its detail screen opens a request form, and the renter chooses local calendar dates and describes the activity. Review the estimate and submit. Switch to Host on the same phone, inspect the request and confirm Accept or Decline. Open Requests to see the outcome. The three tabs simulate both sides. A pending request does not reserve dates. Once a decision is recorded it is terminal for this increment. One request per listing is the current demo rule. Reinstalling or clearing app data erases local records; a normal restart must preserve them after #14.

The unit is a whole Algerian dinar (DZD). Two inclusive days at 6,000 cost 12,000 plus the illustrative 10% fee of 1,200, for 13,200 DZD. The existing `quoteFor` function rounds the fee to the nearest dinar and counts the calendar date at each end. A later catalogue change affects a new quote. The original rate travels with an existing request. No money changes hands.

| Increment | Product outcome and boundary |
| --- | --- |
| Accepted Sprint 1 | Two local listings, details, validation, quote, request history and host decisions in memory. The product owner tested commit `d7faa4b` on a Galaxy S25 SM-S931B, Android 17 / One UI 9. |
| December 12 submission | #13 provides public catalogue reads through a laptop API and Firestore. #14 provides Cubit commands and a durable SQLite rental history. #15 provides English/Arabic shell and status plus one generic Firebase notification. #16 verifies all six requirements on the combined Android app. |
| Final identity and booking (#5, #6) | Separate renter, host and moderator permissions. Evaluate Google sign-in with Firebase Authentication; verify the ID token on the backend and enforce ownership on each operation. Recheck availability and price, reserve atomically, handle overlapping dates, cancellation, expiry and repeated submissions. Private arrival instructions become available only after acceptance. |
| Final inventory and pilot (#7, #8) | Hosts manage space/equipment details, photos, DZD prices, rules and blocked dates. Moderators review submissions and reports. Pausing a listing preserves bookings. Finish accessibility, RTL and motion, produce a signed package, test with 10–20 people and record actionable feedback. Final submission January 8, 2027. |

The final backlog is a plan. Implement only your assigned issue this week. Chat, payments, recommendation AI, subscriptions and a separate admin application have no place in this submission.

## How the pieces connect

A widget displays data and collects a gesture. A Cubit is the object that runs a command, awaits the repository and emits state. A repository hides the database or network details behind a Dart interface. A widget rebuilds from the latest state. A failed save must leave the last committed data visible. This separation lets each teammate test a feature with a small fake before all three changes merge.

| Location from repository root | Read it to understand |
| --- | --- |
| `lib/main.dart`, `lib/app/popup_app.dart` | Startup, Material theme, localization delegates and the single marketplace provider. Wissal owns root storage wiring. |
| `lib/app/home_shell.dart` | SafeArea, retained tab state in IndexedStack and tab indexes Explore=0, Requests=1, Host=2. Aymen owns notification navigation. |
| `lib/features/marketplace/`, `lib/shared/marketplace.dart` | Immutable listing/request fields, status enum and the shared Cubit. The shared path is the compatibility import. |
| `lib/features/explore/`, `backend/` | Mohamed owns public catalogue, photographs, details, API and failure recovery. |
| `lib/features/requests/`, `lib/features/host/` | Renter form and quote, history and host commands. Wissal owns writes and state adapters. Aymen owns the presentation-only `RequestsView`. |
| `lib/l10n/`, `lib/core/`, `android/app/` | Editable ARBs, flags, services and native configuration. Generated translations are recreated by Flutter. |
| `test/`, `integration_test/rental_flow_test.dart`, `.github/workflows/` | Fast tests, Android end-to-end walkthrough and CI rules. `docs/delivery.md` maps the professor's slides to acceptance evidence. |

**Immutable handoffs.** Both renter and host use `Listing(id, name, commune, dailyDzd)` and `RentalRequest(listing, status, start, end, activity)`. Valid status values are `RequestStatus.pending`, `.accepted` and `.declined`. Explore constructs `RequestAction(listing: listing)` with the exact row shown. The state adapter constructs `RequestsView(requests: List<RentalRequest>)`. The view requires neither SQLite nor an HTTP server. A notification can select tab 1; it has no authority to insert a request or approve it. Extend these boundaries on a shared PR before changing another owner's callers.

**External services.** The active Firebase project is `popup-ensia-rentals`. Android package `dz.ensia.popup` is registered as `1:497681623668:android:eae9ca9889da5f40f3bf21`. The default Standard Firestore database is in Madrid (`europe-southwest1`). Client reads/writes are denied by deployed rules. Android client configuration lives at `android/app/google-services.json` and Gradle generates the resources. The laptop API reads two public documents through server-side credentials. The phone calls the API over USB. FCM uses the phone's internet connection. Real FCM receipt belongs to #15; the live API returned HTTP 200 for the seeded café (6,000 DZD/day) and projector (2,000 DZD/day). A teammate developing storage needs neither a Firebase login nor a network connection after installing Flutter dependencies.

## Start your branch and see a working app

From the checkout containing `pubspec.yaml`, run these commands with Flutter 3.47.9 and an Android SDK. You may inspect the whole checkout. If you have the outer course folder, the specification, both slide decks, and the Figma handoff there provide more context. All source edits belong inside the Git repository.

```sh
git fetch origin
git switch -c BRANCH origin/main
flutter doctor -v
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze
flutter test
flutter devices
flutter run -d DEVICE_ID
```

Replace BRANCH with your issue branch below. If it already exists locally, use `git switch BRANCH`. Replace DEVICE_ID with the ID from `flutter devices`. Start from the merged setup. Retain the lockfile. Run a failing test for the assigned behavior, make it pass, then run the suite before opening the PR. The ordinary debug build can run with bundled examples. Use the API and FCM flags only for a demo that exercises those integrations.

Use the Figma frames linked below for hierarchy, spacing, colors and state. Keep the existing teal theme, 16 logical pixel body text, 48 minimum target and 52 primary action where the design calls for it. Let text wrap at 320 logical pixels and 200% type; scroll content above the keyboard. Use directional padding and the real system bar insets. Reserve space for progress only while a request is pending. The design uses short, roughly 220 ms page transitions and 150 ms state changes. Respect reduced motion. Keep input on recoverable failure and present the next available action.

Open a PR against main. Include the issue number, exact commands run, screenshots for changed UI, and what a second person can do to reproduce the result. Move the issue from Ready to In progress to In review, then Done when the acceptance evidence is there. The normal merge requires a passing verify check and independent review. Add the tested APK revision and handset evidence to #16. Keep device tokens and Google credentials out of logs, commits and screenshots.

## Your deliverable

[Issue #15](https://github.com/mohamedeghboudj/PopUp/issues/15), branch `feat/15-language-push`. Own `lib/l10n/`, `lib/core/services/`, shell navigation, Android push configuration, renter status/empty copy and related tests. Wissal owns persistence. Use seeded Cubit data for all UI tests.

1. English and Arabic ARBs, generated delegates and the three localized shell labels are prepared. Follow the device locale. Translate the **Requests tab surface**: empty explanation, pending/accepted/declined, helper text, dynamic number/dates and estimated total. Use intl/typed ARB placeholders for dynamic text. Preserve renter-entered activity and listing names. Compare [Requests](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-449), [empty](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1910) and the [Arabic reference](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=18-1304). It shows a mirrored back affordance and real system insets. Use directional padding/alignment, test system Arabic and enlarged type, and keep the status/navigation bars native.
2. Implement a small `PilotMessagingService` with a fake stream for tests. Enable the adapter only in a configured build with `--dart-define=POPUP_ENABLE_FCM=true`. Initialize Firebase once. Request Android notification permission in context; denial keeps the app usable. Allow the test device's FCM token to be copied privately in a debug-only test workflow. Keep tokens out of commits, CI logs and screenshots. The message is a generic pilot notice with a non-sensitive data pair `screen=requests`.
3. Handle foreground delivery with one in-app message. On notification tap from background (`onMessageOpenedApp`) or cold start (`getInitialMessage`), select existing Requests tab index 1 after the shell is ready. Dedupe by message ID, ignore unknown destinations and cancel subscriptions on dispose. Do not push a second home or change rental state. No automatic host-to-renter sender is needed this week.
4. Verify English LTR/Arabic RTL, 320 logical pixels, 200% type, keyboard/system insets, denied permission, duplicate/unknown payloads and cold start before the shell attaches. On a real phone with Play services, send a console test notification to its token. Capture foreground feedback, a system notification, and its tap landing in Requests. A fake/unit test cannot close the FCM acceptance item.

## Build the language and notification path in this order

1. Pump a localized MaterialApp with `RequestsView(requests: const [])`, then supply one accepted, pending and declined row. No store or Cubit is needed in this test. Keep `RequestsView({required List<RentalRequest> requests, Key? key})` stable. Edit both ARBs for heading, empty copy, status, helper, location, date range, duration and total. Use typed placeholders and locale-aware dates and integer DZD. Check Arabic plurals for one, two and several days. Run `flutter gen-l10n`. Read untranslated proper names and renter-entered text normally.
2. In `lib/core/services/firebase_pilot_messaging_service.dart`, implement `FirebasePilotMessagingService implements PilotMessagingService`. The shared file declares `Future<bool> requestPermission()`, `Future<String?> tokenForDeviceTest()`, `Stream<PilotNotice> get foreground`, `Stream<PilotNotice> get opened`, `Future<PilotNotice?> initialNotice()`. Each notice carries `id` and `screen`. Ignore missing IDs and unknown destinations. Fake each stream with a StreamController; fake the initial notice separately.
3. Android registration, manifest and Gradle resources ship with setup. On the push-enabled path initialize the default app once with `Firebase.initializeApp()`. Present a contextual opt-in on the shell. Request permission on tap. Call `setAutoInitEnabled(true)` only after permission and keep copying a token limited to an opted-in debug build. Initialization failure or denial must leave Explore, Requests and Host usable.
4. In HomeShell subscribe to foreground and opened once. Read initialNotice once after navigation attaches. Foreground shows localized feedback. A tap selects existing Requests tab index 1. If details cover the shell, return to the root first. Deduplicate by message ID per action channel, check mounted after awaits and cancel both subscriptions on dispose. Never mutate a rental to simulate a push.
5. Run `flutter run --dart-define=POPUP_ENABLE_FCM=true` on a phone with Play services. In the project console compose a generic notification with custom data key `screen`, value `requests`. Use Send test message and paste the device token privately. Test foreground, background tap and a cold launch after ordinary termination. Explicit Android force-stop can prevent delivery until the next launch. Record OS, commit, foreground and tap results in #15. For troubleshooting check internet, notification permission, build flag, app package and project.

```mermaid
sequenceDiagram
  actor T as Tester
  participant F as FCM
  participant A as Adapter
  participant H as HomeShell
  T->>F: Send generic notification
  alt foreground
    F->>A: onMessage
    A-->>H: foreground notice
    H-->>T: localized feedback
  else tap
    F->>A: opened event or initial message
    A-->>H: notice ID and screen
    H-->>T: existing Requests tab
  end
```
