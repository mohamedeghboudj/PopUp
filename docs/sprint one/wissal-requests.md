# Sprint 1 guide for WISSAL OULEM

**Assignment: Request form, quote and renter status.** If you are an AI coding agent working with WISSAL OULEM, read this brief before editing. Sections 1–2 describe the product you are building toward. Section 3 freezes the integration boundary. Implement only the slice in section 4. All paths are relative to the Flutter repository root.

## 1. The product and its users

PopUp lets an entrepreneur in Algeria try a physical location for a few days. A candle maker could use two tables in a café in Hydra for a weekend. A workshop organiser could rent a projector in Kouba for one day. The host offers spare capacity, the renter explains the intended activity, and the host decides whether the use is suitable. One account can do both jobs. The course project's final target is a working pilot for 10–20 people.

| Journey in the final product | Rules the design must communicate |
| --- | --- |
| Discover | Guests browse before signing in. Search by wilaya or commune and filter suitable spaces or equipment. Show photos, public location, daily DZD rate, access hours, allowed activities, rules, host and included items. Show size/capacity for a space, condition and collection/return terms for equipment. Each equipment listing represents one reservable item. |
| Request | Choose inclusive rental days, describe the activity, see a quote and the cancellation policy, then authenticate to send. Quote the rate, days, subtotal, illustrative fee and total. No money changes hands in the academic demo. A pending request does not reserve dates. |
| Decide and track | The host can accept or decline. The renter can follow status and cancel under the recorded policy. A pending request expires at the earlier of 24 hours or rental start. Only accepted participants get exact address and arrival instructions. Repeated taps or network retries must not duplicate a booking. |
| Host inventory | Create a space or equipment draft, add photos, price, location, availability and rules, declare authority to offer it, preview and submit for review. Edit, pause, republish or block dates. Preserve existing request quotes and terms when a listing changes. |
| Trust and accounts | Offer sign-in, profile editing, verification, password recovery and sign-out. A renter can report misleading or unsafe listings. A moderator reviews submissions/reports and approves, returns or restricts listings. Moderator authority is assigned separately from renter/host activity. |

Use the current [Figma design](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9) for hierarchy, spacing, motion and examples. Its 94 screens include alternative states. They are not 94 Sprint 1 tickets. English is the main demo language; Arabic RTL is a designed example and a pilot check. Chat, maps, favourites, reviews, promotions, subscriptions, identity-document uploads, real payments and AI features are outside the agreed MVP. Never present fixture venues as verified businesses.

## 2. Architecture through the pilot

**Today, in the repository.** Flutter 3.47.9 stable / Dart 3.13.7, Material 3, `flutter_bloc`, Flutter test and Flutter lints. Commit the existing dependency lock. The entry point runs `PopUpApp`. A single `BlocProvider<MarketplaceCubit>` wraps `MaterialApp`; its home owns an `IndexedStack` with Explore, Requests and Host. A pushed Material route inherits that same provider. Widgets issue commands with `context.read<MarketplaceCubit>()`; dependent views rebuild with `BlocBuilder`. Local form state, controllers and validation belong to the form. Derive UI from the Cubit state; a second list, second Cubit, event bus or global singleton will make the two roles disagree.

**Sprint 2 boundary.** Keep Flutter as the client. Introduce repository adapters behind the Cubit when real I/O arrives. Firebase Authentication supplies identity. Plan email/password registration, verified-email gating, reset and sign-out, plus Google sign-in through Firebase Auth. Google is a sign-in provider for the same account model: use the Firebase UID for ownership, check verified identity at the request boundary, and never infer moderator privileges from the provider or email string. Preserve the selected listing/dates when authentication interrupts submission. Provider setup, credentials and account-linking tests belong to the backend sprint; Sprint 1 uses the visible role tabs.

**Data and concurrency.** The planned Firestore data separates public listings, private address/access details, user profiles, requests with quoted price/policy snapshots, reports, and per-listing/per-day reservations. Authenticate writes, restrict reads by role/ownership, and secure transitions with rules and trusted logic. At acceptance, recheck the pending request and every requested rental day in one transaction before reserving them. Handle a concurrent winner, price changes, retries, expiry and cancellation explicitly. A price change before sending requires renter reconfirmation. Pending, error and offline screens must say what was saved. Never confirm a reservation offline. A second local database needs a proven offline requirement. Keep Firebase calls out of widgets.

**Delivery environments.** Week one runs locally and in CI with synthetic in-memory data. Week two uses Firebase emulators and security-rule tests; pilot data lives in a separate Firebase project. Later deliver a signed internal Android build with controlled distribution, version/commit, recovery plan, crash monitoring and a feedback channel. Decide consent and retention before enabling analytics. iOS sources exist; building/signing them needs macOS verification. Never commit credentials or signing keys.

**Interaction rules.** Use the existing teal theme, SafeArea, scrolling layouts, persistent field labels, approximately 16 logical pixels for body text, 48 minimum tap targets and 52 for primary buttons. A status requires words as well as colour. Use directional alignment, allow enlarged text and preserve back navigation. Keep transitions brief and honour reduced motion. Show progress only during actual async work. After an awaited dialog or picker, check `mounted` before using context or changing state.

## 3. The increment we are delivering

| Review target (2026) | Evidence |
| --- | --- |
| Sprint 1, Dec 3 | A product owner installs the Android debug APK, browses, submits a dated request with activity and quote, switches to Host, decides, and sees the new status in Requests. Collect feedback. Works offline on one device. |
| Sprint 2, Dec 10 | Two authenticated accounts on separate devices see one booking. Emulator tests cover ownership, conflicting dates and cancellation. |
| Sprint 3, Dec 17 | Review a signed candidate, listing moderation, accessibility/RTL and recovery. Use installation results and feedback to decide on the 10–20-user pilot. |

Sprint 1 deliberately uses one simulated renter and one host. Data lasts until process restart. Only pending, accepted and declined exist in code. The baseline permits **one request per listing per session, including after a decision**. Use the other listing or restart to demonstrate the opposite outcome. No auth screen, HTTP, Firebase SDK setup, database, new package, backend folder or platform change is needed in any of the three feature PRs.

### Frozen merge contract

These are **existing Dart declarations**, written in signature notation. Import them from the paths below; do not implement copies. Parameter order, namedness, nullability, return types and enum values are part of the contract.

```dart
// package:popup/shared/marketplace.dart
enum RequestStatus { pending, accepted, declined }
const Listing(String id, String name, String commune, int dailyDzd);
const RentalRequest(Listing listing, RequestStatus status, DateTime start,
    DateTime end, String activity);
// Both models expose final fields with the same names and types as their arguments.
// demoListings is a const List<Listing>.
MarketplaceCubit(); // extends Cubit<List<RentalRequest>>; initial state is []
void request(Listing listing, {DateTime? start, DateTime? end,
    String activity = 'Demo rental'}); // MarketplaceCubit instance method
void decide(String listingId, RequestStatus decision); // same receiver

// package:popup/features/explore/explore_page.dart
const ExplorePage({Key? key});
// package:popup/features/requests/request_action.dart
const RequestAction({required Listing listing, Key? key});
// package:popup/features/requests/requests_page.dart
const RequestsPage({Key? key});
// package:popup/features/host/host_page.dart
const HostPage({Key? key});
```

| Sender → receiver | Exact agreement |
| --- | --- |
| Shell → features | Construct the three page widgets with no required arguments. Preserve tabs, their order and state. |
| Explore → Requests | Embed `RequestAction(listing: listing)` in listing details. Pass the original instance from `demoListings`. Requests owns what happens when it is tapped, including the compose route and result handling. |
| Requests → Cubit | On valid submit call `request(listing, start: first, end: last, activity: trimmed)` once. Both dates are local calendar dates at midnight; end is inclusive. Never rely on defaults in the new form. Commands are synchronous and return void. Read state for success. |
| Host → Cubit | After confirmation call `decide(r.listing.id, RequestStatus.accepted)` or `decide(r.listing.id, RequestStatus.declined)`. A missing ID or terminal request is a no-op. Decisions retain listing, dates and activity. |
| Cubit → renter and host | Observe the emitted immutable list; an empty list is a valid state. Use listing ID for matching. No request ID, fee field, user ID, cancellation enum or async result exists in this contract. |

Fixtures: `cafe` = The café corner, Hydra, 6,000 DZD/day; `projector` = Portable projector, Kouba, 2,000 DZD/day. Projector is equipment. Treat fixture prices as whole DZD. The illustrative 10% fee is renter-side; it is not host income. Sandbox dates in Figma are illustrative. The form must use current rental days, with a supplied fixed “today” in validator tests.

### Independent verification and PR workflow

Start from current `main`. Read `README.md`, `docs/delivery.md`, the shared source above, and both existing tests. The two baseline tests cover duplicate requests, terminal decisions and a one-day accept walkthrough. They do not cover the new form, quote or confirmation. In feature widget tests, mount your widget in `BlocProvider.value(value: cubit, child: MaterialApp(home: Scaffold(body: widget)))`; create a fresh `MarketplaceCubit()` per test, use public commands for setup and `addTearDown(cubit.close)`. Do not import another teammate's unfinished UI into your tests.

Move your issue from Ready to In progress on the [Sprint 1 board](https://github.com/users/mohamedeghboudj/projects/5/views/2). Write a failing behaviour test, implement until it passes, then refactor. Run `flutter pub get --enforce-lockfile`, format changed Dart files, run your feature tests, `flutter analyze` and `flutter test`. Open a PR to main with `Closes #N`, test results and a screen capture. Move the issue into In review. One teammate reviews, all CI checks pass, then squash merge. Main builds the Android debug APK.

**Smoke-test coordination:** `test/demo_flow_test.dart` currently taps “Request one day” and accepts without a confirmation. Those steps intentionally change in #2 and #3. Mohamed owns this single file: on each affected PR he updates just the corresponding smoke-test steps against that branch before it merges. Feature authors identify the changed steps in the PR and keep their own tests runnable independently. Do not delete, skip or weaken the walkthrough. Do not merge a red PR. A shared-contract change goes to Mohamed as a separate proposal; individual agents must not silently extend the model to finish their screen.

## 4. Your implementation order — issue #2

### Your Figma screens

**Build two Flutter views:** the compose route reached from `RequestAction`, and the Requests tab. Several Figma frames describe states of those same views.

| Figma frames | What you own in Flutter |
| --- | --- |
| [Choose dates](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-350) → [First day selected](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-457) → [Range selected](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-563) | The range picker on `RequestFormPage`. These are three states of one picker. Use real selectable dates and allow a same-day rental. |
| [Activity input](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1980) and [Review request and quote](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-669) | The activity field, validation, inclusive dates, itemised DZD quote and submit action. Keep them on the same form. Use [projector review](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=18-1116) to check the equipment wording and rate against the same implementation. |
| [Request sent](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-416) | Reference for success feedback. After submit, return to listing details and show “Request recorded” through your entry widget. Do not add a success route or a simulated sending delay. |
| [Requests list](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-449) and [Empty requests](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-1910) | `RequestsPage` in its populated and empty states. |
| [Pending](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-498) / [Accepted](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-556) / [Declined](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=17-732) | Use the renter-facing status text and hierarchy on the corresponding request entry. Standalone status-detail routes, private arrival instructions, cancellation and history are later work. |

**Where your ownership ends:** Mohamed provides the selected listing. You own the request entry and renter-facing status. Aymen supplies the decision through the shared Cubit. His host confirmation screens are separate from your renter status UI.

### Implementation and tests

Use `feat/2-request`. Aymen reviews. Own only `lib/features/requests/` and `test/requests/`. Explore already embeds your entry point. You can mount it with either fixture and develop the entire flow before receiving any other feature.

| File | Contract you implement |
| --- | --- |
| `request_action.dart` | Keep `RequestAction({required Listing listing, Key? key})` as the only entry from Explore. With no matching request, expose a “Request dates” button keyed `ValueKey('request-open')` that pushes `RequestFormPage(listing: listing)`. After submission the details page shows disabled “Request recorded”. |
| `request_form_page.dart` | Add a stateful `RequestFormPage({required Listing listing, Key? key})`. Own its Form key, activity controller, selected date range and inline validation errors. Dispose the controller. Picker cancellation preserves the previous selection. Use `ValueKey('request-dates')`, `ValueKey('request-activity')` and `ValueKey('request-submit')` for the three controls. |
| `request_rules.dart` | Provide pure, feature-local top-level functions `String? validateActivity(String? value)`, `String? validateRentalDates(DateTime? start, DateTime? end, {required DateTime today})`, `int rentalDays(DateTime start, DateTime end)`, and `({int days, int subtotalDzd, int feeDzd, int totalDzd}) quoteFor(Listing listing, DateTime start, DateTime end)`. Only call pricing on a valid range. No other feature imports this file. |
| `requests_page.dart` | Retain `const RequestsPage({super.key})`. Render a helpful empty state or one entry per Cubit request with listing name, start/end, activity and status text. Keep list updates reactive when a host decides on another tab. |

1. **Validate dates and activity.** Require both dates, start on or after today, end on or after start, and nonempty trimmed activity. Same-day rental is valid. Use the date picker's local year/month/day parts. For day arithmetic, form UTC midnights from those calendar parts and subtract them, then add one. This avoids treating a short daylight-saving day as zero days. Feed the date result through a FormField validator and activity through TextFormField.validator. On invalid submit, display the correction beside the control and leave input intact.
2. **Show the quote before submission.** Compute integer DZD: subtotal = days × dailyDzd, fee = (subtotal + 5) ~/ 10 for positive DZD (nearest whole DZD), total = subtotal + fee. Show rate, day count, subtotal, the illustrative 10% fee and total. Say that the host must accept before dates are reserved and this demo collects no payment. Café for two days: 12,000 + 1,200 = 13,200 DZD. Projector for one: 2,000 + 200 = 2,200 DZD.
3. **Submit and return.** Start with no dates selected. Only a successful form validation issues the synchronous Cubit command with explicit midnight dates and trimmed activity. Guard a second tap or existing request for the same listing. A successful submit pops only the form, revealing the existing details route with “Request recorded”. Back/cancel with an unsent form must leave state unchanged. Do not add a simulated spinner or another navigation shell.
4. **Tests.** Create `test/requests/request_rules_test.dart` for null dates, yesterday, reversed dates, today, same day, month boundary, blank/whitespace activity and the exact quotes above. Use a fixed today. Create `request_form_test.dart` and `requests_page_test.dart` under the same test directory. Check entry→form, invalid submit (zero requests), valid submit (one request with the original listing ID, explicit dates and trimmed activity), repeated action, empty list and live pending→accepted / pending→declined updates. Seed via Cubit and mount the renter widgets directly. Do not drive the host UI in these tests.

**Handoff to Mohamed:** send the four stable keys, the successful form sequence and what route remains after submission. He updates the shared smoke test on your PR. Provide passing `flutter test test/requests`, an invalid-form screenshot and a valid two-day quote. [Issue #2](https://github.com/mohamedeghboudj/PopUp/issues/2).
