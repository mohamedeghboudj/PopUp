# Mohamed Charaf Eddine Deghboudj | Catalogue API and release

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

[Issue #13](https://github.com/mohamedeghboudj/PopUp/issues/13), branch `feat/13-catalog-api`. Own `backend/`, `lib/features/explore/`, `test/explore/` and the integration evidence in #16. Start the loopback contract server today with `python backend/serve.py`. Connect a phone using `adb reverse tcp:8787 tcp:8787` and run Flutter with `--dart-define=POPUP_API_BASE_URL=http://127.0.0.1:8787`. This is the debug build. The phone can use USB for the API and Wi-Fi for FCM.

1. Implement `HttpCatalogRepository(http.Client client, Uri origin)` against the committed `CatalogRepository.fetch() → Future<List<Listing>>`. GET `/v1/listings` returns `{"listings":[{"id":"cafe","name":"The café corner","commune":"Hydra","dailyDzd":6000}, ...]}`. Keep the IDs `cafe` and `projector` because the details screens use them. Validate IDs, unique rows, nonempty names and positive integer DZD. Time out promptly. An empty valid response gets an empty state. Invalid responses get a retry affordance and clearly labelled local examples.
2. Keep the existing loopback HTTP contract in fixture mode for independent development. Add a server-side Firestore reader for `publicListings/{id}` using the Google Cloud Firestore server client. Put credentials behind Application Default Credentials on the laptop. Return only the public allowlist, in café/projector order. Fail explicitly with 503 on upstream failure. Ship a development seed command for the two synthetic records and run it against the emulator first. Verify a changed daily rate reaches the phone. Deploying the server is unnecessary for the USB demo.
3. Have an Explore Cubit trigger one load and retry on demand. No HTTP calls from build methods. Inject the repository at the Explore boundary. Keep the fallback fixtures offline and pass the **displayed Listing instance** through details to `RequestAction`. Wissal snapshots it at submit. Confirm that changing a subsequent API rate cannot rewrite an older request.
4. Test good/empty/invalid/slow/unavailable responses, retry, successful navigation for both IDs and fixture fallback. Run `python -m unittest discover -s backend`, `flutter test test/explore`, and the full suite. Attach the HTTP response and Explore screenshot for the same rate. Label fixture, emulator and cloud tests accurately.

**Design.** Match the [Explore frame](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-2) and [space details](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-293). Preserve the photograph, actual status-bar inset and accessible tap targets. Empty, loading and retry belong in the existing content area.

**Integration.** Review shared-file changes with their owner. After #13–15 pass, own [#16](https://github.com/mohamedeghboudj/PopUp/issues/16). Run both rental decisions on Android, force-stop/relaunch without clearing app data, then test Arabic, backend loss and the real FCM tap. Record the merged SHA, successful CI, APK, handset, screenshots and which evidence proves each requirement.

## Build and prove the catalogue path

1. Contract-test the endpoint before changing Explore. A missing document is absent inventory. Both absent returns 200 with an empty list. Malformed data, timeout or unavailable source returns 503. Read only the two named documents; reduce each to id, name, commune and positive integer dailyDzd. Reject Boolean rates. Seed with create-only writes so an operator's edited price survives a second seed.
2. In Explore data implement `HttpCatalogRepository(http.Client client, Uri origin, {Duration timeout})`. Decode UTF-8 response bytes. Reject wrong envelope, unknown or duplicate IDs and partly malformed arrays. Return stable café/projector order. Inject a mock HTTP client for status, invalid JSON, slow response, empty inventory and changed-rate tests.
3. Put `CatalogCubit` under Explore logic. Initialize once, coalesce overlapping refreshes, avoid emit after disposal and close owned clients. Inject a repository into ExplorePage for tests. Distinguish successful empty inventory from network failure; Retry must replace examples with fresh backend data. Preserve the listing instance through details and request form.
4. Open the laptop endpoint, then the debug app using the USB instructions below. Change the synthetic café rate to 6,500, refresh and verify a two-day quote of 14,300. An older snapshot should still quote its original price. Restore the demo rate afterwards. Stop the API, refresh, observe labelled examples, restore and retry. Record which checks used a fixture, an emulator and the live database.
5. Wissal consumes only RequestAction's immutable listing. Aymen consumes no catalogue service. Attach HTTP, phone and revision evidence to #13/#16; leave final integrated evidence until their two branches merge.

```mermaid
sequenceDiagram
  actor R as Renter
  participant E as Explore Cubit
  participant API as Laptop API
  participant DB as Firestore
  R->>E: Open or refresh
  E->>API: GET /v1/listings
  API->>DB: Read two named documents
  alt valid result
    DB-->>API: public data
    API-->>E: 200 listings
    E-->>R: current prices or empty inventory
  else failure
    API-->>E: 503 or connection failure
    E-->>R: labelled examples and Retry
  end
```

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
