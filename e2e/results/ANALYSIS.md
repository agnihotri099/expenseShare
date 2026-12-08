
## 6. Analysis: what is fixed, what is not, and what is environment

### Targets vs. outcome

| Target | Outcome |
|---|---|
| 0 failed load ops | **Met** (3019 ops, 0 failed; was 100 failed = the group-screen query denied for every member). |
| UI: all steps pass | **Idle: 48 pass, 2 slow, 0 fail** (50 steps; the suite grew from 44 – new steps cover the P0/P1 behaviour). The 2 slow steps are explained below. **Under the 100-user load: 6 steps fail** (see "Under load"). |
| Security edge cases all pass | **78 / 82.** The 4 failures (EX-05/06/07/08) are **not expressible in Firestore security rules** and need a callable/trigger – see below. |
| B01 < 4 s | **Not met as defined (6.3 s), met for login itself (B01b = 3.7 s).** B01 also contains the app's deliberate 1.8 s splash. In this sandbox ~2.5 s of B01b is the e-mail pre-check hitting its new 2.5 s timeout (the Functions host is unreachable here); against a reachable Functions host that wait is the callable's real latency. |
| C14 < 2.5 s | **Not met (2.8 s) and not an app problem:** the split screen itself renders in **226 ms** (C14b); the rest of C14 is the test's own taps, fixed sleeps (~0.9 s) and screen transitions. The split math was also reduced from 3 computations per build to 1. |
| Fan-out / hot-path p99 | **Partly demonstrated, not a clear win under identical load.** Client round-trips for a 100-person expense dropped from ~100 sequential awaits to 1 batch + 12 parallel batches (EX-16: 168 ms vs 308 ms, emulator). Under the *same concurrent* conditions as the baseline: expense_create p99 119 s → 87 s, friend_request p99 52.6 s → 32.2 s, settlement p50 23.8 s → 12.4 s, **but friend_accept p50 22.6 s → 27.8 s (worse) and the journey phase wall time is unchanged (130 s → 129 s)**. |

### Why the load latencies are still large
The 100 clients each hold 5 live listeners against ONE single-process Firestore emulator that also evaluates `get()` / `getAfter()` in the security rules. Every write fans out to the listeners of everyone it touches, and the emulator serialises that work; the Node client itself was not the bottleneck (event-loop lag p99 46 ms). The new rules add reads per write (membership/friendship checks, one `getAfter` per notification), which costs the emulator time too. **These absolute numbers say nothing about production**; Firestore at scale does not behave like a single JVM. What the run does show reliably is correctness under concurrency (0 failures, one username winner out of 100 concurrent claims, no duplicate friendships).
Friend-graph phase wall time grew (131 s → 163 s) because group creators now befriend every member of their group first: the new rules require real friendships, so the fixture issues more requests.

### Under load (UI)
With 100 users hammering the emulator the on-device UI is slow enough that login → dashboard exceeds 25 s (B01–B04) and a sign-up exceeds 15 s (E06–E07). The baseline failed the same way. This is emulator saturation (CPU shared by the AVD, the JVM and 100 SDK clients on one machine), **not** evidence about production capacity, and it was not improved by the changes.

### What the rules cannot enforce (needs a callable / trigger)
- **EX-05/06/07** – shares must sum to the bill, payers must sum to the bill, no negative shares. Firestore rules have no loops or sums.
- **EX-08** – you can still impose an expense on a non-friend (rules cannot check friendship for every element of a free-form list).
- **FR-07 cooldown / pending cap** – per-pair duplicates are now impossible (deterministic id, rule-checked) but one account can still send one request to each of many strangers; a rate limit needs a function.
- **GR-02 at scale** – member friendship is verified for up to 9 members per write (the rules' access-call budget); larger groups grow by successive additions. Unsettled-balance protection when leaving a group is client-side only.
- `users/{uid}` can still be read **by uid** (friend flows need a friend's name/e-mail). Listing and e-mail queries are denied, so there is no bulk enumeration, but anyone who learns a uid can read that profile.

### Not verified here
- The Firestore emulator **does not enforce the 10 / 20 access-call limit** (probe P3 in `e2e/rules-probe/`). Notifications therefore go out in batches of ≤ 8 with one `getAfter` each, but production behaviour of repeated `getAfter` on the same document is untested.
- Cloud Functions (`searchUsers`, `resolveLoginIdentifier`) are called at a hard-coded production URL and were never exercised. With `/users` no longer listable, **add-friend-by-e-mail now requires the `searchUsers` callable to be deployed** (the old direct-query fallback is gone). Covered only by unit tests with fakes.
- Settle-up is now **payer-only** (a UX change): if a friend owes you, the screen says so and asks them to record the payment.
- Dotted usernames are no longer accepted for new accounts (`^[a-z0-9_]{3,20}$`); existing dotted usernames are untouched and `resolveLoginIdentifier` still accepts them.
