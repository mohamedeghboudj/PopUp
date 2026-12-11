# Wissal Oulem | SQLite and Cubit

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

[Issue #14](https://github.com/mohamedeghboudj/PopUp/issues/14), branch `feat/14-local-rentals`. Own `lib/core/database/`, `lib/features/marketplace/`, request storage, the request form's save path, the host confirmation's decision path and their tests. Aymen owns renter status/empty copy and navigation. Coordinate only the small composition change for the root Cubit. Keep `lib/shared/marketplace.dart` as the compatibility export.

1. Implement `SqliteRentalRequestStore` against the checked-in `RentalRequestStore`. The exact operations are `Future<List<RentalRequest>> load()`, `Future<void> insert(RentalRequest request)` and `Future<void> decide(String listingId, RequestStatus decision)`. On a duplicate, invalid transition or failed write, throw and let the Cubit translate this into a user-facing result. Use a fake store for Cubit tests.
2. Create version 1 of `popup.db` with sqflite and path.join. Table `rental_requests`: `listing_id TEXT PRIMARY KEY`, `listing_name`, `commune`, `daily_dzd INTEGER`, `start_day`, `end_day`, `activity`, `status`; all required. Store local calendar dates as YYYY-MM-DD, preserve the quoted daily rate, trim activity, and validate inclusive range, price and status in the repository. Store only synthetic course data. List requests in deterministic insertion order. Insert pending once; update with bound parameters where ID matches AND status is pending. Exactly one changed row means success. Preserve the entire row on a failed transition.
3. Inject storage into the single `MarketplaceCubit` at the app root. Expose async `load`, `request` and `decide`. Retain arguments used by Sprint 1 callers. Return a typed outcome with success and a stable reason (duplicate, invalid, conflict, storage failure); UI maps it to localized copy. Expose loading, ready and failure plus the last committed requests. Update existing list consumers together if the state type changes. Keep synchronous fake I/O out of production. Result and persisted state must agree across retry/restart; serialize commands where concurrent reloads could overwrite newer state.
4. Restore before showing an empty inbox. Disable a pending submit/confirm, show progress while actually saving, retain input and show retry on failure. Pop only after success and check mounted after await. Preserve the one-request-per-listing rule, both terminal outcomes and the shared quote formatter. No cross-account booking or vacancy claim.
5. Red/green tests: insert → reopen → reload; confirm → reopen → reload; duplicate insert and second decision rejected; parameterized apostrophes and Arabic text; failure leaves UI and previous state intact; update one listing only. Include a real SQLite test (Android or on-disk FFI) and force-stop/relaunch evidence on Android.

**Design.** Use [review request and quote](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-669) and [host confirmation](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-899). Keep button size, keyboard-safe scrolling, inclusive dates and the existing confirmation. Hand Aymen the stable status enum and failure reason names.

## Build the storage path in this order

1. In `lib/core/database/rental_database.dart`, open `popup.db` at the platform database path and create schema version 1 in onCreate. Inject the opener to make an isolated on-disk test possible. Next to `rental_request_store.dart`, implement the store. Use required TEXT for names, status, date-only ISO strings and activity. Require a positive daily_dzd and one of the three enum names. Use bound values including Arabic and apostrophes. Read in rowid order; past requests must still load.
2. Insert all snapshot fields together. Map a duplicate PRIMARY KEY to duplicate. Decide with one conditional statement: `UPDATE rental_requests SET status = ? WHERE listing_id = ? AND status = 'pending'`. Zero changed rows means conflict. After a committed write publish that mutation. A redundant read failing after commit must never report the original write as rejected.
3. Adopt the existing types in `lib/features/marketplace/logic/rental_state.dart`. Specify `MarketplaceCubit(RentalRequestStore store) extends Cubit<RentalState>`. Export state from the compatibility barrel. Commands: `Future<RentalResult> load()`, `Future<RentalResult> request(Listing listing, {DateTime? start, DateTime? end, String activity = 'Demo rental'})`, `Future<RentalResult> decide(String listingId, RequestStatus decision)`. State fields are `phase` and `requests`. Return `RentalResult.success()` or `RentalResult.failed(reason)`. Reasons are duplicate, invalid, conflict and storage. Serialize writes and reloads. Preserve committed rows on failure.
4. Search for every MarketplaceCubit constructor and list-based BlocBuilder, including tests. Inject a fresh fake store in widget tests and SQLite at the root. Load once at creation. RequestsPage owns loading, failure/retry and ready branches; the ready branch calls RequestsView. Aymen can test that view directly. Keep the form and host dialog open until a successful result. Disable the pending action and guard mounted after await.
5. Prove real storage on device by submitting café, noting quote and dates, force-stopping through Settings and reopening from the launcher. Accept through Host and repeat restart. Repeat decline with projector. Capture both sides of each restart without clearing data. The fixture catalogue suffices for this entire issue.

```mermaid
sequenceDiagram
  actor R as Renter
  participant UI as Form
  participant C as MarketplaceCubit
  participant DB as SQLite
  R->>UI: Submit reviewed dates and quote
  UI->>C: request(displayed listing, dates, activity)
  C->>DB: Insert pending snapshot
  alt commit succeeds
    DB-->>C: one row inserted
    C-->>UI: ready and success
  else duplicate or I/O error
    C-->>UI: typed failure and prior records
  end
  Note over C,DB: Relaunch loads committed rows before showing empty
```
