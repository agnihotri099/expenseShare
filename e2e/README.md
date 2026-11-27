# ExpenseShare E2E regression & stress suite

Branch: `e2e-regression-stress`. Nothing in `lib/` was changed.

## What it is

| Part | Where | Tool |
|---|---|---|
| On-device UI journeys (login, sign-up, add expense, group, settle, validation edge cases) | `integration_test/app_e2e_test.dart` | Flutter `integration_test` + `flutter drive` on a **real Android emulator** |
| 100 concurrent users, full app flow, latency (p50/p95/p99) | `e2e/load/stress.mjs` | Firebase JS SDK, one isolated client per user |
| Edge cases / abuse / races against the real `firestore.rules` | `e2e/load/edge.mjs` | same |
| Report | `e2e/report/generate_report.mjs` → `e2e/results/REPORT.md` | |

Backend = **Firebase Auth + Firestore emulators** (`firebase.e2e.json`), so the 100-user run never touches production
(no real accounts, no quota, no cost). The Android emulator's DNS is routed to a local NXDOMAIN sink
(`e2e/fake_dns.py`) so the app cannot reach any Google host.

## Run it

```bash
e2e/run_e2e.sh        # ~25 min: env → UI (idle) → UI under 100-user load → scaling → edge cases → report
```

Prerequisites (one-time): Android SDK `emulator` + `system-images;android-34;google_apis;x86_64`, an AVD named
`e2e_pixel`, KVM, Node 22, Java 17 (firebase-tools is pinned to 13.x because 14+ needs JDK 21), Flutter.

Individual pieces:

```bash
e2e/start_env.sh                                   # emulators + Android AVD
(cd e2e/load && node seed.mjs)                     # fixtures: alice/bob/carol, group "Flat"
E2E_LABEL=idle flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_e2e_test.dart -d emulator-5554 [--dart-define=E2E_ONLY=C]   # groups A-E
(cd e2e/load && USERS=100 node stress.mjs)         # also USERS=10/50 for the scaling table
(cd e2e/load && node edge.mjs)
node e2e/report/generate_report.mjs
```

## Honest limits

* Latency is measured against the Firestore **emulator** (single JVM, no network distance). Compare runs to each
  other; do not read the milliseconds as production numbers.
* The 100 users are 100 isolated SDK clients in one Node process, not 100 devices. The *app's own* UI is driven on one
  emulator, concurrently with that load.
* The app calls Cloud Functions (`searchUsers`, `resolveLoginIdentifier`) at a **hard-coded production URL**
  (`IdentifierFunctionsClient`), so they cannot be redirected to an emulator without changing `lib/`. Add-friend-by-search
  is therefore not UI-tested; friendships are seeded through the same write path the repository uses.
* The Android debug manifest gained `usesCleartextTraffic` (debug builds only) to reach the emulators over HTTP.
