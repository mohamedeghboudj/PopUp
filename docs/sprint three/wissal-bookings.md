# Wissal Oulem | Connected bookings and SQLite

Sprint 3. Two-phone rental. Delivery target December 26, 2026.

**December 25 setup update.** Google sign-in is enabled. The registered Android application has both Android and web OAuth clients. Keep email/password and phone off. Use the same registered signing certificate on both pilot phones, or register your own public debug fingerprints for local development. Do not share keystores. After #30 merges, start from the latest main. Use fixtures until both mobile features and the hosted database connection are ready. Check [#20](https://github.com/mohamedeghboudj/PopUp/issues/20) for the verified service status.

## 1. The product and where we are today

Read this as a first-day handoff. You can read every tracked folder of PopUp to understand the work. The last part names the files you change and the tests that prove you are finished. Other members work at the same time. Keep the contracts in part 2 unchanged so their work joins yours without a rewrite.

PopUp helps a small business in Algeria try an activity for a short time. A candle maker needs a corner of a café for a weekend. Another renter needs a projector for one day. A host already has the place or the equipment. A renter must see the rules and the full cost, select dates, describe the activity and ask the host. A host must know which item the request concerns and decide whether to accept. A renter should come back later, understand the decision and find the arrival details only when entitled to them.

Use the café in Hydra at 6,000 DZD per day and the projector in Kouba at 2,000 DZD per day. Two days at the café cost 12,000 DZD plus a 10% service fee of 1,200 DZD. The estimate is 13,200 DZD. We use integer amounts. A same-day rental counts as one day. Waiting for a host means Pending. It is possible to save a pending request successfully. The dates become reserved only on acceptance. There is no real payment, deposit, refund, chat or delivery service in this pilot.

**What already works.** In Sprint 1 the team built browsing, details, a form, a quote, a renter history and a host decision on one Android phone. Sprint 2 added a Python catalog with server-side Cloud Firestore, Cubit coordination, SQLite, English and Arabic Requests and an optional console notification through Firebase Cloud Messaging. Explore has bundled fallback examples. A saved request keeps the listing and daily price even if the catalog later changes. The local demo allows one request per listing. A host decision updates both tabs on the same phone. The server in that demo only reads listings. A notification opens a tab and cannot approve a booking.

Sprint 2 closed on December 18. The product owner reported everything working on the Samsung Galaxy S25 SM-S931B, One UI 9.0 and Android 17. Baseline commit `7d13843` passed 68 Flutter and four Python checks with additional Android verification. Separate per-state phone receipts were not supplied. The next release needs its own evidence. Report real results only.

**Sprint 3 goal.** By December 26 one signed-in renter should submit from a phone on mobile data and a different signed-in host should answer from another network. Turn the development laptop off. The renter refreshes, sees the server result and can reopen the app. A second host must be refused. Two competing accepts for the same item and day must never both win. The product owner needs an installable Android demo with a clear, recoverable cold start.

**What stays for later.** Sprint 4 targets a small pilot of 10–20 volunteers by January 8. It includes host editing, restricted moderation, offline listing drafts with an Android worker, targeted push after committed actions, optional aggregate analytics, one Remote Config announcement and a signed build. The rollout stays free. Do not introduce a second database, billing, photo storage, payment screens, chat or a new web dashboard in this sprint. The complete Figma file describes more states than this release needs.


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


## 3. Wissal’s implementation and verification checklist

Own #6 on `feat/6-connected-bookings`. Your goal is to replace the temporary RentalWorkspace body with the renter and host journeys. Mohamed supplies the server, including the transaction and price checks. Aymen supplies identity, language selection and the shell. Begin with injected data. You can complete the mobile work without waiting for credentials.

### Files and calls you own

1. Read `lib/features/marketplace/rental_workspace.dart` and `test/connected/workspace_test.dart`. Keep the public constructor exactly as supplied. Inside that widget create a BlocProvider for the new Cubit, keyed by UID and workspace. A saved tab must never open a workspace missing from account.roles. Use a single instance for both tabs. Call refresh on first open and on returning to the inbox. Aymen already owns the app bar, bottom navigation and account menu.
2. Add `lib/features/marketplace/connected/booking_cache.dart` with `BookingCache()`, `Future<List<Booking>> read(String uid, Workspace workspace)`, `Future<void> replace(String uid, Workspace workspace, List<Booking> rows)` and `Future<void> close()`. Open a separate sqflite file `popup_bookings.db`. Version 1 uses `snapshots(uid TEXT, workspace TEXT, id TEXT, payload TEXT, PRIMARY KEY(uid, workspace, id))`. Require all columns, use placeholders and serialize with jsonEncode(row.toJson()). Read with jsonDecode and Booking.fromJson. Replace only the authenticated scope in a transaction. If one insert fails, roll back the deletion too. Never import the old anonymous history. Never persist the private arrival field in this cache. Fetch it only after a fresh authorized read. Close the handle on disposal.
3. Also persist uncertain submissions in `outbox(uid TEXT, id TEXT, payload TEXT, PRIMARY KEY(uid,id))` using `Future<void> remember(String uid, BookingDraft draft)`, `Future<List<BookingDraft>> pending(String uid)` and `Future<void> forget(String uid, String id)`. Save the immutable draft before transmitting it. On a timeout offer a manual retry with the same ID. A recorded server result with that ID can clear the pending entry. Keep other users’ data isolated. This is a recovery mechanism for user-initiated requests. Background synchronization of listing drafts belongs to Sprint 4.
4. Add `booking_cubit.dart` beside the cache. Implement `BookingCubit({required Account account, required Workspace workspace, required RentalApi api, required BookingCache cache})` extending `Cubit<BookingState>`. Publish `BookingState` with immutable `List<Booking> rows`, `bool loading`, `bool stale`, `String? busyId` and `String? errorCode`. Implement `Future<void> refresh()`, `Future<void> submit(BookingDraft draft)`, `Future<void> decide(String id, HostDecision decision)` and `Future<void> cancel(String id)`. Serialize writes and reads. Await the API response before showing success. On conflict refresh through an internal read function to avoid waiting for a command behind yourself. Guard isClosed after every delayed call. Ignore stale results when the session changes. A local cache failure after server success should show a cache warning and recover via a read. Never create another server request just to repair local storage.
5. Wire tab 0 for the renter to the existing ExplorePage. Add an optional `ValueChanged<Listing>? onRequest` constructor argument to ExplorePage and ListingDetailsPage, forwarded through the card. With no callback keep the existing RequestAction and demo behavior. With a callback use the selected listing and open the connected form via `BlocProvider.value` with the existing booking Cubit. The details route must receive the callback explicitly because it is pushed above the workspace provider. Preserve the optional repository. Limit this change to routing. Leave the HTTP client and refresh UX to Mohamed.
6. Add `connected_request_form.dart` in your connected folder. Use `ConnectedRequestForm({required Listing listing, super.key})` and the existing validation and quote helpers. Keep the dates and activity visible after failure. Select at most 14 inclusive days. Block blank or longer than 280 character activities. The server enforces the Algiers start time. Call BookingDraft.create once after validation, using formatIsoDate for the dates. Keep the draft through uncertain retries. Price changes require the renter to review the new amount and confirm a new ID. Close the page only on a confirmed result. Use safe keyboard scrolling and handle Back during a write.
7. Add `booking_inbox.dart` with `BookingInbox({required Workspace workspace, super.key})`. Use it for tab 1 of both roles. Render a first-load spinner, translated empty explanation, rows with a stale warning on refresh failure, retry and explicit pull-to-refresh. For each request show the server’s status, dates, activity and authoritative total. Add `BookingDetails({required String id, super.key})` which follows the current row by ID. Show accepted arrival text only for the authorized renter with a fresh accepted response. Never put arrival instructions into a push, log or generic error.
8. Host tab 0 shows only catalog entries whose IDs appear in account.ownedListingIds. Reuse the existing catalog repository and imagery. An empty list is valid. Host tab 1 shows authorized incoming rows. Open the confirmation dialog before sending accepted or declined. A pending row may have actions only when current. Disable both controls until the operation finishes. For cancellation require confirmation, explain that the pilot has no charge and let the server enforce eligibility. Expired and declined rows stay readable. Remove actions on a stale result and fetch again.
9. Add `booking_copy.dart` for new English and Arabic booking messages keyed by the active locale. Reuse existing AppLocalizations where possible. Keep the new UI aligned with the RTL example. Do not edit Aymen’s ARBs in parallel. Keep a list of additional keys for consolidation during integration.

### Work through the actual Figma states

- Form, quote, sending and success use [Choose dates 6:350](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-350), [Your request 6:669](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-669), [Sending request 17:383](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-383), [Request sent 17:416](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-416), [Review request 18:1116](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=18-1116).
- History, pending, arrival, declined, expired and empty use [Requests 17:449](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-449), [Request details 17:498](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-498), [Request details 17:556](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-556), [Request details 17:732](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-732), [Request details 17:765](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-765), [Requests 17:1910](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1910).
- Host review and decisions use [Your hosting 17:796](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-796), [Review request 17:854](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-854), [Confirm acceptance 17:899](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-899), [Request accepted 17:933](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-933), [Decline request 17:964](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-964), [Request declined 17:1609](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1609).
- Cancellation and recovery use [Cancel request 17:603](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-603), [Request cancelled 17:635](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-635), [Cancel booking 17:1948](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1948), [Request not sent 17:1798](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1798), [Dates unavailable 17:1832](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1832), [Price updated 17:1865](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1865), [Updated request 18:1489](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=18-1489). The sample reason fields are illustrative. Do not add a reason field to the frozen API.

### Your test sequence

Add tests in `test/connected/bookings/`. Mount a MaterialApp with the existing localization delegates and RentalWorkspace. Use a renter account with FixtureApi and then a different host fixture with ownedListingIds containing cafe. Force errors before successful retries. Prove a double tap sends only one request. Prove that loading old rows cannot enable actions, that logout hides a late result, and that a renter cannot see another account’s history. Verify the exact total on both devices and a mixed-script activity. Add `integration_test/connected_cache_test.dart` using a separate temporary database. Close, reopen and verify a UID and role change. Verify a failed transaction leaves the prior snapshot. Attach the tests, screenshots and any remaining real-phone steps to #6.
