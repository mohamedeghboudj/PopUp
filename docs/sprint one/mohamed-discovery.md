# Sprint 1 guide for MOHAMED CHARAF EDDINE DEGHBOUDJ

**Assignment: Discovery and integration.** If you are an AI coding agent working with MOHAMED CHARAF EDDINE DEGHBOUDJ, read this brief before editing. Sections 1–2 describe the product you are building toward. Section 3 freezes the integration boundary. Implement only the slice in section 4. All paths are relative to the Flutter repository root.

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

## 4. Your implementation order — issues #1 and #4

### Your Figma screens

**Build two Flutter views:** the Explore tab and a reusable listing-details route. The four frames below show those views with different inventory.

| Figma frames | What you own in Flutter |
| --- | --- |
| [Explore • spaces](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-2) and [Explore • equipment](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=18-817) | `ExplorePage`: use the listing-card hierarchy from these two frames to show both local fixtures in one scrollable list. The café and projector must each open their own details. Search, filters and separate category routes can wait. |
| [The café corner • space details](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=6-293) and [Portable projector • equipment details](https://www.figma.com/design/LtmbdjnlNLOvfEgPzI86t9/PopUp?node-id=18-1070) | `ListingDetailsPage(listing: …)`: adapt facts, location, daily price, rules and access/pickup information to the selected listing. Use one route for both fixture types. |

**Where your ownership ends:** you own the details layout and the placement of its primary action. Embed Wissal’s `RequestAction(listing: listing)` there. She owns the button behaviour, dates, quote and submission. Issue #4 is a device walkthrough across all three slices and adds no screens.

### Implementation and tests

Use branch `feat/1-explore`. Wissal reviews your feature PR. Your feature paths are `lib/features/explore/` and `test/explore/`. Your separate integration duties cover the existing full-app smoke test and device rehearsal. A shared file being under your stewardship does not imply it needs an edit.

1. **List.** In `explore_page.dart` retain `const ExplorePage({super.key})`. Build a scrollable card for each entry in `demoListings` with name, commune, a human-readable daily DZD rate and a visible “Space” or “Equipment” label. Use the existing assets/theme or Material icons. Keep presentation metadata local to Explore, keyed by stable IDs rather than by translated names. No search backend or image downloads for this slice.
2. **Details.** Add `lib/features/explore/listing_details_page.dart` with `const ListingDetailsPage({required this.listing, super.key})` and `final Listing listing`. Push it with `MaterialPageRoute<void>` from the tapped card. Use the original listing's name, commune and price. For `cafe`, show the sample space facts (25 m², up to 12 people, tables, daily access 09:00–18:00). For `projector`, show a single unit, HDMI/power cables and pickup/return hours. Avoid publishing an exact address. Keep back navigation usable at large font sizes.
3. **Handoff.** Render exactly one `RequestAction(listing: listing)` on the details page inside the app's existing provider. Do not call `request` from Explore, create a compose page, calculate a fee, or inspect renter form state. Test the public widget input, not its internal button text. This works on day one with the baseline widget and after Wissal merges.
4. **Tests first.** Add `test/explore/explore_page_test.dart`. Verify that both cards and daily rates appear. Tap each card in a separate fresh harness, check the correct facts and retrieve `tester.widget<RequestAction>(find.byType(RequestAction)).listing`. Assert its identity matches the tapped fixture. Exercise back and select the other item. Check the projector page never shows café capacity. Assert that simply opening details leaves the Cubit empty.
5. **Integrate the two behaviour changes.** Keep the café name, navigation icons and the ability to return to the three tabs stable. When #2 is ready, update the smoke test on that PR to open the compose route, select a valid range, fill activity, submit and return from details. When #3 is ready, update its host step to confirm the dialog before reading renter status. Use the keys listed below. Base the second PR's smoke change on the already merged first change. Verify both features together before cutting the candidate.

| Screen | Stable testing hook agreed with its owner |
| --- | --- |
| Request entry / date picker / activity / submit | `ValueKey('request-open')`, `ValueKey('request-dates')`, `ValueKey('request-activity')`, `ValueKey('request-submit')` |
| Host accept / decline (per item) | `ValueKey('host-accept-${r.listing.id}')`, `ValueKey('host-decline-${r.listing.id}')` |
| Host dialog confirmation | `ValueKey('host-confirm')`; Cancel never issues a command. |

**Issue #4, after integration.** Download the successful main APK, install on an Android test phone, and record commit, build/run URL, device and Android version. Ask the product owner to request the café for two days, explain the 13,200 DZD estimated total, switch to Host and accept, then find the decision in Requests. Try the declined path with the projector or a fresh session. Record what the tester completed unaided, their first hesitation, and one prioritised follow-up issue. Day 6 is the rehearsal; Day 7 is the review.

**Ready for review:** attach both listing screenshots and output from `flutter test test/explore`. Show that details open with the correct object against the unchanged baseline request widget. Keep the integration/device evidence on [issue #4](https://github.com/mohamedeghboudj/PopUp/issues/4) and the feature changes on [issue #1](https://github.com/mohamedeghboudj/PopUp/issues/1).
