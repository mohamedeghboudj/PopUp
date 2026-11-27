# Delivery blueprint

Three contributors, one Flutter app, one main branch. Sprint 1 is seven calendar days from kickoff. Sprints 2 and 3 are proposed one-week increments, subject to the review after each sprint.

| Sprint | Product backlog in priority order | Acceptance at review |
| --- | --- | --- |
| 1 • Try a rental | Discover a space or equipment item, request dates, review the quote, see status, switch to host, accept or decline, return to renter. Collect feedback. | Install one Android APK and complete the walkthrough offline on a phone. Relaunch clears sample data. |
| 2 • Share a real booking | Firebase Authentication, Firestore listings and requests, host ownership, rules, private access details, duplicate-safe submission, atomic acceptance and cancellation. Cover overlapping rentals and permission denials in emulator tests. | Two accounts on different devices observe the same accepted request. Only one competing acceptance can reserve a listing-day. |
| 3 • Release to a small pilot | Basic listing submission/review, reporting, English UX and Arabic RTL check, accessible forms, network recovery, signed Android test distribution, consent and feedback. Fix blockers before expanding to 10–20 volunteers. | Install a versioned candidate, test renter and host journeys on devices, record feedback and decide whether to expand or roll back. |

### Sprint 1 ownership

| Owner / ticket | Independent edits | Done when |
| --- | --- | --- |
| MOHAMED CHARAF EDDINE DEGHBOUDJ / Discover | `lib/features/explore/`, `test/explore/` | Cards for both listing types, details, commune, daily DZD, distinct space/equipment facts. The request action opens the agreed request form. Widget tests verify both details and the selected listing passed to the form. |
| WISSAL OULEM / Request | `lib/features/requests/`, `test/requests/` | Request form selects valid inclusive dates, requires activity, shows daily rate × days plus a disclosed 10% demo fee, and submits once. Requests shows pending, accepted and declined. Tests cover empty activity, reversed/past dates, same-day totals and a second tap. |
| AYMEN ZAHZOUH / Host | `lib/features/host/`, `test/host/` | Host inbox handles empty, pending and decided requests. Accept or decline with confirmation. A final decision cannot be applied twice. Widget tests seed the shared Cubit directly and verify both decisions. |

### Integration contract

The baseline includes two immutable listings, one Cubit per app session, and an IndexedStack shell. Explore owns listing presentation. Requests owns the compose route and status list. Host owns the decision UI. Each feature can mount its own widget with a fresh Cubit and fixed fixtures. Keep native files, dependencies, CI and shared state under one integration owner (Mohamed). Use the fields and entry points in `lib/shared/marketplace.dart` and the compose page as the contract. Extend them in a dedicated small PR if pilot feedback requires it. Team members can work simultaneously after branching from the initial commit.

### Daily delivery

Day 1: install and run the baseline, agree demo criteria, write the first failing test in each slice. Days 2–3: implement by slice and open small draft PRs. Day 4: merge the first passing slices and walk through the merged app. Day 5: complete validation, empty states, duplicate actions and accessibility. Day 6: freeze scope, run a device rehearsal and fix blockers. Day 7: install the artifact from main, run the product-owner review, record feedback in issues and hold a 15-minute retrospective.

Use a short branch per issue and a PR to main. Author runs format, analyzer and tests. One other teammate reviews. Squash merge after a green Mobile check. Main builds a debug APK for internal feedback. Download from the run's Artifacts section, unzip, install on an Android test phone and record commit, device and outcome. Debug keys on different machines or CI runs may differ. Uninstall an earlier demo before installation if Android reports a signature conflict. Sprint 3 owns the stable, privately held pilot signing key.

### Environments and data

Sprint 1 local and CI use only deterministic in-memory fixtures. Use synthetic data. The Host tab deliberately previews the second role on one device. Sprint 2 adds repository adapters at the Cubit boundary, Firebase emulators for development/CI, then a separate pilot Firebase project. Store public listing data separately from private arrival instructions. Firestore rules and trusted booking transitions must enforce role and ownership. Use one reservation document per listing and local rental day in a transaction, keyed by listing and date. Recheck the quoted price, request status and all requested days before writing. No acceptance while offline. Add SQLite only if a later offline requirement justifies a second persistence layer.

Sprint 3 adds a tagged candidate, controlled distribution, crash reporting and a simple feedback form. Decide consent and retention before enabling analytics. Defer AI, payments, chat and extra frameworks. iOS source is included, with device build/signing verification on macOS before claiming iOS delivery.

[Firebase transaction documentation](https://firebase.google.com/docs/firestore/manage-data/transactions)
