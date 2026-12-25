# Sprint 3 | Two phones, one booking

The December 26 goal is a renter on mobile data seeing a decision from a host on another network, with the development laptop off. [Sprint board](https://github.com/users/mohamedeghboudj/projects/5/views/7) and [milestone](https://github.com/mohamedeghboudj/PopUp/milestone/3).

**December 25 setup update.** Google sign-in is enabled. The registered Android application has both Android and web OAuth clients. Keep email/password and phone off. Use the same registered signing certificate on both pilot phones, or register your own public debug fingerprints for local development. Do not share keystores. After #30 merges, start from the latest main. Use fixtures until both mobile features and the hosted database connection are ready. Check [#20](https://github.com/mohamedeghboudj/PopUp/issues/20) for the verified service status.

## 1. Who changes what

| Owner | Issues and handoff | Files |
| --- | --- | --- |
| [Mohamed](sprint%20three/mohamed-api.md) | #28 baseline, #20 Render, #5 server authorization, #29 release | backend, workflow, Android client configuration, Explore data and logic, test/explore/catalog_test.dart |
| [Wissal](sprint%20three/wissal-bookings.md) | #6 booking commands, history, cache, competing accepts | RentalWorkspace, marketplace/connected, ExplorePage and details routing, test/connected/bookings and cache integration test |
| [Aymen](sprint%20three/aymen-account.md) | #21 Google login, workspaces and preferences | main.dart, features/account, demo_config.dart, ARBs and test/connected/account |

### Checkpoints

- **December 18**. Accept Sprint 2 on the product owner’s report, freeze #28 and test each branch against injected boundaries. The original December 17 connectivity checkpoint has no recorded device proof.
- **December 19–20**. Review the setup PR. Check a cold catalog fetch on mobile data and register real Android signers. Each person demonstrates one independent failure test. If the service is waiting on the operator, keep the mobile work moving against fixtures.
- **December 21–22**. Verify sign-in, role switching, host assignment and API authorization. Exercise the rental screens and a persisted retry independently. Review the emulator race and the Figma comparisons.
- **December 23–24**. Merge reviewed work with green CI. Run the full two-device workflow on different networks with one common signed build. Repeat after restarting, changing user and losing the connection.
- **December 25–26**. Reserve time for fixes, recheck the merged SHA, publish an installable APK and attach real evidence to #29. Keep any unverified acceptance criterion open. Sprint 4 begins December 27.

The shared branch is `setup/sprint-3`. Until the PR lands use it as the base for independent work. Keep all shared types frozen. Coordinate proposed signature changes in #28 with a test before changing a second branch.

## 2. How the parts connect

### Understand the checkout before opening an editor

The repository is `mohamedeghboudj/PopUp`. Read the tracked project freely. Start with `README.md`, `docs/delivery.md` for historical behavior, `docs/roadmap.md` for decisions and `docs/screens.md` for the full Figma inventory. Use `git ls-files` to see the actual list. The three archives under `docs/sprint two/` explain the submitted build. If old instructions disagree with the current scope, use the Sprint 3 code and this handoff. Do not scan unrelated files on someone’s computer for keys. The project is public.

| Where | What happens there |
| --- | --- |
| `lib/main.dart`, `lib/app/popup_app.dart`, `lib/app/home_shell.dart` | Flutter starts, creates the shared local MarketplaceCubit and MaterialApp, then builds a three-tab demo. The shell subscribes to notices and guards routes during a save. The app can start without messaging. Keep this as the default until the connected entry is ready. |
| `lib/core/config/demo_config.dart` | Build-time flags select the API origin and messaging. A flag is compiled into the binary. Restart with a new build to change it. |
| `lib/core/services/` | The pilot service contract and Firebase adapter translate incoming messages. Only a supported destination opens Requests. The console pilot uses consent. Sending automatic notifications is future work. |
| `lib/features/explore/` | ExplorePage chooses the injected repository or the HTTP implementation. CatalogCubit.refresh publishes loading, ready or unavailable. The details page receives the selected Listing. Artwork and facts live in listing_presentation.dart and assets/explore/cafe.jpg. |
| `lib/shared/marketplace.dart` and `lib/features/marketplace/` | The shared file exports the original models, state and Cubit. MarketplaceCubit serializes local commands. It emits after a successful save. The old RequestStatus has only pending, accepted and declined. Keep this demo intact. The new RentalWorkspace entry point belongs to the authenticated journey. |
| `lib/features/requests/` | RequestAction opens the form. The rules file validates activity, handles dates, calculates the quote and formats DZD. RequestsPage reacts to state. RequestsView renders cards and translated status. The data folder has the local store interface and SQLite implementation. |
| `lib/features/host/` | HostPage groups pending and decided rows. HostRequestCard opens the guarded confirmation. A write failure keeps the dialog open. A stale decision triggers a read. Reuse this interaction in the new workspace. |
| `lib/core/database/rental_database.dart` | Opens popup.db once per wrapper and creates the original rental_requests table. Its primary key is the listing. This table has no user identity and cannot safely become a signed-in history. |
| `lib/l10n/` and `l10n.yaml` | English and Arabic source strings generate Dart accessors. Edit source ARBs only. The account owner manages the existing pair. Booking copy lives in an independent helper for this sprint. |
| `lib/core/connected/rental_api.dart` | The shared Dart contract, records and HTTPS adapter. Screens call Cubit methods. Cubits call these methods. The adapter sends the token, decodes JSON and maps errors. |
| `backend/` | catalog.py projects public fields. serve.py keeps the original USB GET service. api.py exposes the Flask app. bookings.py runs authorization and Firestore transactions. assign_host.py is a private operator command. test_*.py covers boundaries. |
| `android/`, `ios/`, `firebase.json`, `firestore.rules` | Android package dz.ensia.popup has the client Firebase file, locale config and notification declarations. The debug cleartext exception is for the original loopback demo. Direct mobile Firestore access stays denied. iOS is outside this Android acceptance. |
| `test/`, `integration_test/` and `.github/workflows/mobile.yml` | Test small functions, widget journeys and real Android plugins separately. GitHub verifies dependency resolution, server tests, formatting, analysis and Flutter tests. Pushes to main and manual runs also produce a debug APK. |

### What changed at the Sprint 3 starting line

The new branch supplies a working Flask factory, a Firestore booking service, Python tests, an HTTPS client, immutable Dart records, a widget boundary and a test double. The shared classes compile alongside Sprint 2. There is no signed-in end-to-end UI in this starting commit. The Flutter shell has not yet switched to the new client. The stock APK still demonstrates one device. The class `RentalWorkspace` deliberately shows a tab label until Wissal replaces its body. That gives Aymen a real constructor he can call on day one.

Two phones must agree on a server decision. The server verifies the Firebase ID token, derives the caller’s UID, checks the selected capability and checks ownership. The UI can decide where a button belongs. Only the API can authorize the action. Firestore holds the shared record. An account-scoped SQLite copy helps the user read recent history when disconnected. Preferences hold small choices. The phone never approves a booking offline.

```mermaid
sequenceDiagram
  participant R as Renter phone
  participant A as Flask API
  participant D as Firestore
  participant H as Host phone
  R->>A: POST /v1/requests with stable ID
  A->>D: Verify renter, terms and open days
  D-->>A: Pending request
  A-->>R: Pending snapshot for local cache
  H->>A: GET /v1/requests?workspace=host
  A-->>H: Only this host's rows
  H->>A: PUT decision with accepted
  A->>D: Check owner, expiry, rate and days in a transaction
  D-->>A: Commit the decision and day locks together
  A-->>H: Accepted or controlled conflict
  R->>A: Refresh renter history
  A-->>R: Accepted with private arrival instructions
```

### Fixed boundaries between branches

Treat the declarations below as the integration contract. A name beginning with a lower-case letter after a dot is called on an instance. A Future means you await the result and handle failure before changing the screen. Every team member gets the same types. Import `package:popup/core/connected/rental_api.dart`. Do not copy a second model into a feature folder.

```dart
enum Workspace { renter, host }
enum HostDecision { accepted, declined }
enum BookingStatus { pending, accepted, declined, cancelled, expired }
typedef IdTokenReader = Future<String?> Function();

abstract interface class RentalApi {
  Future<Account> me();
  Future<Account> addRole(Workspace role);
  Future<List<Booking>> inbox(Workspace workspace);
  Future<Booking> submit(BookingDraft draft);
  Future<Booking> decide(String id, HostDecision decision);
  Future<Booking> cancel(String id);
}
```

- `HttpRentalApi(Uri origin, http.Client client, IdTokenReader readToken)` takes an HTTPS origin without a path. The owner closes the HTTP client at session end. The reader must check that the current Firebase UID still equals the UID that created this session, then obtain a fresh SDK ID token. It may return null after logout. The adapter refuses redirects and insecure origins. It allows 15 seconds to read a token and 60 seconds for the HTTP response. A timeout does not tell us whether a write committed.
- `Account(String uid, Iterable<Workspace> roles, Iterable<String> ownedListingIds)` stores the allowed roles and assigned items. A new identity can have no roles. Enabling Host permits the workspace. The operator assigns specific existing listings separately. One user may use both roles. Nobody can approve their own rental.
- `BookingDraft.create(listingId: ..., startDay: ..., endDay: ..., activity: ..., dailyDzd: ...)` generates a random 32-character lower-case hex ID. Hold the object through transport failures. `BookingDraft.fromJson` reconstructs the same ID after a restart. `toJson()` produces exactly the six submission fields. If the user changes the terms, get explicit confirmation and create a fresh draft. Avoid automatically resending any write.
- `Booking` holds the draft, listing name, commune, status, UTC expiresAt, feeDzd, totalDzd and optional arrival. Use `booking.id` or `booking.draft.id`. `Booking.fromJson` and `booking.toJson()` round-trip a server snapshot. Do not infer a final status by looking at the clock on a phone. Treat cached entries as previous observations until refreshed.
- `RentalWorkspace(account: account, workspace: workspace, api: api, tab: index, key: ValueKey(...))` lives in `lib/features/marketplace/rental_workspace.dart`. Aymen supplies the scaffold, safe insets, the selected index and the signed-in session. Wissal supplies the body and the booking Cubit. Use a key derived from UID and workspace, stable across tab changes. The first tab is Explore or My Listings. The second is My Requests or Incoming Requests. Indices are 0 and 1. A workspace change resets the index. No second top-level navigation bar.
- `FixtureApi(Account(...), rows: [...])` in `test/support/connected_fixture.dart` implements the six methods. Seed one instance per test. Set `api.failure = const ApiFailure('timeout')` and clear it with `api.failure = null` to test retry. This object only demonstrates widget behavior. The emulator tests prove server rules. Never import a test fixture in lib.


### Exact server agreement

Use `Authorization: Bearer <Firebase ID token>` for every private route. The two public reads need no identity. The interface uses UTF-8 JSON and HTTP 200 for success. A Firestore administrative credential belongs only on the server. Never pass a UID or a fee as authority in the request body.

| Call | Input | Success |
| --- | --- | --- |
| `GET /health` | None | `{"ok":true}` without a database read. |
| `GET /v1/listings` | None | `{"listings":[...]}`. A listing contains id, name, commune and dailyDzd. Existing Explore callers keep working. |
| `GET /v1/me` | Verified identity | `{"uid":"sample","roles":["renter"],"ownedListingIds":[]}`. |
| `PUT /v1/me/roles/renter` or `/host` | No body needed | Same account shape. Adds one capability using an array union. No public moderator option. |
| `GET /v1/requests?workspace=renter` or `host` | Verified identity with that role | `{"requests":[...]}`. The server filters on renterUid or hostUid. The pilot query caps the result at 100 and sorts that batch by creation time. Pagination beyond that cap is deferred. |
| `POST /v1/requests` | Exactly the draft below | `{"request":{...}}`. A matching retry returns the saved result. |
| `PUT /v1/requests/{id}/decision` | `{"status":"accepted"}` or `{"status":"declined"}` | The owning host gets the committed request. A repeated identical decision returns its saved state. |
| `PUT /v1/requests/{id}/cancel` | `{}` | The renter may cancel a pending request or an accepted booking before it starts. Only this booking’s day locks are released. |

```json
{
  "id": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
  "listingId": "cafe",
  "startDay": "2027-01-02",
  "endDay": "2027-01-03",
  "activity": "Candle workshop",
  "dailyDzd": 6000
}
```

Use a fresh ID and valid future dates on a phone. The returned request contains these same fields plus `name`, `commune`, `status`, `expiresAt` (ISO timestamp with UTC offset), `feeDzd` and `totalDzd`. Only an accepted renter receives `arrival`. At this price the fee is 1200 and the total is 13200. Store the returned totals. The server rejects unrecognized submission keys.

A day starts at 09:00 in Africa/Algiers for the two pilot listings. Both end dates count. The accepted range is 1–14 days, the trimmed activity is 1–280 characters and daily rates are positive whole DZD. The 14-day and 280-character limits are small pilot bounds. A pending request expires at the earlier of 24 hours after creation or the start instant. A read computes expired status from server time even if the stored status still says pending. A pending request does not reserve days. Accept reads all deterministic `reservedDays/{listingId}_YYYY-MM-DD` documents before creating any of them and updating `rentalRequests/{id}` in the same transaction. A retried transaction cannot send notifications or update UI. The current rate must match the quote at submission and acceptance. A changed pending quote needs cancellation and a new explicit submission. The pilot collects no money.

| Failure | What the client should do |
| --- | --- |
| 400 `invalid` | Preserve input, show the relevant field error and let the user correct it. |
| 401 `unauthorized` | Stop private reads. End the invalid session or ask the user to sign in again. |
| 403 `forbidden` | Return to a permitted workspace, refresh permissions and disclose no private record. |
| 409 `id_conflict` | The saved ID has different terms. Read the original and ask before creating another request. |
| 409 `price_changed` | Refresh the catalog. Show the previous estimate and the new terms. Require another confirmation. |
| 409 `dates_unavailable` | Keep the activity, explain what happened and open the picker. |
| 409 `expired` or `conflict` | Refresh history. A stale host button must disappear. |
| 503 `unavailable` or `catalog_unavailable`, client `timeout` or `bad_response` | Preserve previous rows with a visible warning. Retry reads explicitly. For an uncertain save fetch the current result or retry the unchanged ID. Never display a false acceptance. |

### The services and who sets them up

The existing Android package is `dz.ensia.popup`. Firebase project `popup-ensia-rentals` has the default Madrid Firestore database. The December 18 billing check returned disabled. Both local debug signing hashes are registered. The project already has the pilot FCM integration. The operator created `popup-rental-api` with a custom data role restricted to the default database. No shared private key belongs in this repo, a mobile build, an issue or a teammate’s prompt.

The initial cloud checks found no Google provider configuration, no pilot owner on the two public listings and no confirmed free Render workspace. Treat the hosted URL, Google account flow and two-device use as pending until #20 and #5 record checks. A 200 on health alone only proves Flask started. Developers can implement and test directly using FixtureApi and the local emulator. The cloud operator owns the remaining setup. If the app asks you to obtain a private server file to run a widget test, fix the injection.

### Working independently

1. Check that the remote is the team repo, run `git status --short` and `git fetch origin`. Protect any local work. Use `origin/main` after #28 merges. Before that merge, use `origin/setup/sprint-3` as the starting commit. Create your own branch from the chosen commit with `git switch -c BRANCH START`. Replace both uppercase words with real names. Never commit into the setup branch.
2. Use Flutter 3.47.9, Dart 3.13.7 and JDK 17 as in CI. Run `flutter doctor -v`, `flutter pub get --enforce-lockfile` and `flutter gen-l10n`. Verify `flutter test test/connected`. Plain `flutter run` still opens the accepted demo. Use widget tests to mount your connected component directly while the other member works.
3. Keep the shared pubspec, lock, API models and route strings fixed. Ask Mohamed through the issue if a change is unavoidable. Write a failing test for a visible behavior, implement it, then clean up. Prefer a small Cubit, an injected interface and Flutter Form validators. Guard mounted and closed state after waits. Use a loading indicator and block duplicate actions while a write is pending. Cancel subscriptions and dispose controllers.
4. Before committing, run `dart format lib test integration_test`, `flutter analyze`, `flutter test` and `git diff --check`. Inspect `git status --short` and stage only your paths. Never commit local build products, generated localization files, credentials or device identifiers. Push with `git push -u origin HEAD`. Open one PR with your issue, changed files, exact commands, actual outcomes and screenshots for UI work. Target main once setup is merged. If submitting earlier, compare with the setup branch first and switch the base to main after it lands.
5. Move your issue from Ready to In progress as you start, and to In review with the PR. The required verify check and one other reviewer protect main. Update your branch when main changes. Do not bypass protections, force-push the shared branch, or close #29 without the two-phone evidence.

### Shared visual rules

[Open PopUp in Figma](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9) and use `docs/screens.md` to find all 94 frames. Compare each assigned frame to the existing app before editing. The 390 × 844 design is a reference size. Keep the Material 3 green seed #106B56, dark text, pale surfaces, rounded cards and current 52-pixel high primary actions. Use real SafeArea and keyboard insets. Keep touch targets at least 48 logical pixels. Test 320-pixel width, text scale 2 and Arabic direction. Never draw a second Android status bar. Scroll long content. Use icons plus words for status. Announce progress and errors. Use current Material route transitions. A different sample price or an email field in the design does not change the Google-only login or server pricing rules. Reuse repeated screens as widget states. Avoid dead links to future features.


## 3. Operator and test runbook

### Operator steps for the live pilot

1. Use the existing [Firebase project](https://console.firebase.google.com/project/popup-ensia-rentals/overview). In Authentication, choose Get started if necessary. Under Sign-in method enable Google, select the project support email and save. Check [Firebase’s Android Google guide](https://firebase.google.com/docs/auth/android/google-signin). No password or SMS provider is needed.
2. Register SHA-1 and SHA-256 for each actual Android signer in the PopUp Android client. From `android/` run `.\gradlew.bat signingReport` on Windows or `./gradlew signingReport` on Unix. This computer’s debug hashes were already registered. A teammate’s debug build is signed differently. Share only public fingerprints. Use one repeatable authorized signing identity for the pilot. A new ephemeral CI debug key is unsuitable for a repeatable Google sign-in test.
3. Download the refreshed Android configuration from Project settings after enabling Google. Check the package, Android client and web OAuth client. Replace only `android/app/google-services.json` with the approved Android client configuration. Confirm the client includes an OAuth type 3 entry. Keep server credentials out of Android. If the consent screen is restricted to testers, add only the two intended testers privately. Follow the [Flutter sign-in guide](https://firebase.google.com/docs/auth/flutter/federated-auth).
4. Confirm a free-only workspace in Render and no billable overages. Use [Render Web Service](https://dashboard.render.com/web/new) with the team repository, branch `main` after the setup PR lands, Python, Frankfurt, Free and root at the repo top. Build with `pip install -r backend/requirements.txt`. Start with `gunicorn --chdir backend --bind 0.0.0.0:$PORT --workers 1 --threads 4 --timeout 90 'api:production()'`. Use `/health` as the health path. Enable deployment from reviewed main. Use Python 3.12.x with an available patch version. Never expose serve.py or a test identity on Render. See [Render free limits](https://render.com/docs/free) and [deployment checks](https://render.com/docs/health-checks).
5. The Google service identity is `popup-rental-api@popup-ensia-rentals.iam.gserviceaccount.com`. Use the restricted account in [Google Cloud IAM](https://console.cloud.google.com/iam-admin/serviceaccounts?project=popup-ensia-rentals). Prefer a short-lived workload identity when available. For a manual JSON credential, have an authorized operator create it only for this service, outside the project, and upload it directly to Render as a secret file named `popup-api.json`. Set `GOOGLE_APPLICATION_CREDENTIALS=/etc/secrets/popup-api.json`. Keep it out of build arguments, logs and chat. Never upload developer ADC. Redeploy, test, then disable and delete superseded keys. If the account forbids keys, keep the restriction and arrange approved federation. [Render secret files](https://render.com/docs/configure-environment-variables) and [Firestore permissions](https://firebase.google.com/docs/firestore/security/iam) describe the service boundary.
6. Check `GET /health` for HTTP 200, `GET /v1/listings` for two public items and anonymous `GET /v1/me` for 401. Record the verified origin on #20. A URL starting with https and no path goes into `POPUP_API_BASE_URL`. Run `flutter run --dart-define=POPUP_API_BASE_URL=https://YOUR-VERIFIED-HOST --dart-define=POPUP_CONNECTED=true --dart-define=POPUP_ENABLE_FCM=true` once #21 wires the entry. Replacing the placeholder is essential. The baseline still uses the one-device UI.
7. Sign in on the host phone and add the host capability. Obtain the matching UID privately in Firebase Authentication. With operator ADC, outside the emulator environment, run `python backend/assign_host.py` from the repo root with the virtual environment active. The prompt hides input. It checks the host role, assigns the two existing synthetic listings atomically and refuses to overwrite another owner. Reopen the host workspace and check both IDs through `me()`. The public route still returns only the four public fields. No UID or credential belongs in a screenshot.
8. Sign in on the renter phone using a different account. Run #29 on separate networks. Keep proof of a fresh rate, decline, accept, cancellation, conflict, forced restart and account change. Include the application commit, signing variant, network conditions, actual device models and redacted results. Never substitute emulator success for this check.


### Local server checks

Use Python 3.12 in an active virtual environment and a current Firebase CLI with Java 21 for the emulator. If your platform uses python3, substitute it for python. The project uses synthetic data in this command.

```sh
python -m pip install -r backend/requirements.txt
python -m unittest discover -s backend -v
firebase emulators:exec --only firestore --project demo-popup "python -m unittest discover -s backend -v"
```

In the initial setup run all 13 Python checks passed with the emulator. Without it three integration checks skip. The production Flask factory was exercised locally against Firestore. Health returned 200, the public route returned two rows and both anonymous and malformed-token identity calls returned 401. This is independent of a Render deployment. Flutter analysis and 73 Flutter tests passed. Test-only fixtures never ship as a login option.

### December 25 operator update

Google is enabled and this computer?s debug SHA-1 matches the Android OAuth client. The refreshed Firebase file contains the web client used by Google Sign-In. Keep the two accounts on different phones and use one identical pilot APK. No server credentials belong on either device.

The Mobile workflow keeps USB as its normal build. Choose **Run workflow**, select main and check **connected** for the hosted smoke build. The job uses the repository variable `POPUP_API_BASE_URL`. Its temporary CI signature is suitable for HTTP and installation checks only. For Google login, use a local build from the same commit on the registered computer. We keep the signing key local. Production signing stays in Sprint 4.

From the repository root in PowerShell, use the following commands after both mobile features are merged. The health route only proves that the process is running. Confirm two rows before packaging. A 503 requires checking the server secret and Firestore access. A 401 on the anonymous profile request is expected.

```powershell
$origin = (gh variable get POPUP_API_BASE_URL).Trim()
if ($origin -notmatch '^https://[a-z0-9-]+[.]onrender[.]com$') { throw 'Check the service URL' }
if ((Invoke-RestMethod "$origin/health").ok -ne $true) { throw 'Service unavailable' }
if ((Invoke-RestMethod "$origin/v1/listings").listings.Count -ne 2) { throw 'Check the catalog' }
flutter build apk --debug --dart-define="POPUP_API_BASE_URL=$origin" --dart-define=POPUP_CONNECTED=true --dart-define=POPUP_ENABLE_FCM=true
if ($LASTEXITCODE) { throw 'Build failed' }
Get-FileHash build/app/outputs/flutter-apk/app-debug.apk
```

The hosted catalog allows 75 seconds for a sleeping service. USB retains the 13-second timeout. Retry starts only when the user taps it. A failed response shows offline examples. Keep those examples distinct from live availability.

### Integration review for #29

1. Record app version, SHA, API deployment, devices, test account roles and the real networks. Exclude UIDs, tokens, emails and private addresses.
2. Check the catalog and sign in as different Google users. Verify the host can see only their inventory. Ask from the renter phone, confirm Pending survives restart and compare the estimated amount on both phones.
3. Accept once, refresh on the renter phone, then repeat for a decline. Check arrival privacy before and after acceptance. A different host must be denied by HTTP even when the UI is bypassed in a controlled test.
4. Race two conflicting approvals against the emulator. Lose a response and replay the same submission ID. Change a price, exercise expiry and cancel a future accepted booking. Check only matching calendar claims are released.
5. Log out and sign in as another user. Check the old account’s history and routes are gone. Verify Arabic, cold-start waiting, retry and a separate real notification check. Attach evidence from the distributed APK.
