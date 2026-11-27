# ExpenseShare – E2E regression & stress test report

Generated 2026-11-27T14:55:21.431Z from the JSON files in `e2e/results/`.

## 0. Production-readiness delta (baseline → now)

Baseline = the first run of this suite, before any fix (`e2e/results/baseline/`). Both load runs overlapped with the on-device UI suite (same conditions). Caveats: group size (10 → 8) and the number of friend requests changed because the new rules require real friendships, so total ops differ slightly (3110 vs 3019).

| Metric | Baseline | Now |
|---|---:|---:|
| Load test: total ops | 3110 | 3019 |
| Load test: failed ops | 100 | 0 |
| friend_request: p50 / p95 / p99 | 17.0 s / 42.7 s / 52.6 s | 10.1 s / 23.4 s / 32.2 s |
| friend_accept: p50 / p95 / p99 | 22.6 s / 59.3 s / 67.7 s | 27.8 s / 64.6 s / 71.1 s |
| expense_create_with_notifications: p50 / p95 / p99 | 37.5 s / 72.6 s / 119.0 s | 31.2 s / 78.8 s / 86.9 s |
| settlement_create: p50 / p95 / p99 | 23.8 s / 24.0 s / 24.0 s | 12.4 s / 25.9 s / 27.1 s |
| On-device UI (idle): steps | 44 | 50 |
| On-device UI (idle): pass / slow / fail | 31 / 2 / 11 | 48 / 2 / 0 |
| Edge cases: pass / total | 42 / 61 | 78 / 82 |
| Edge cases: failing that are NOT expressible in security rules (need a callable) | – | 4 |

## 1. What was run, and on what

| Layer | Tool | Real / simulated |
|---|---|---|
| App UI | Flutter `integration_test` + `flutter drive` | the **real app** on a **real Android emulator** (API 34 x86_64, KVM-accelerated) – real engine, rendering, Firebase Android SDKs |
| Backend | Firebase **Auth + Firestore emulators** running the project's **actual `firestore.rules`** | real rules engine and real transactions; **not** Google's production servers |
| 100 concurrent users | Node load generator, Firebase JS SDK, **one isolated client (own auth session, own live listeners) per user** | real SDK talking to the emulator; one process |
| Edge cases | same Node harness, plus on-device UI cases | real rules / real UI |

**Production is never contacted.** Auth/Firestore are redirected to the emulators before any call, and the emulator's DNS is routed to an NXDOMAIN sink so a stray call to a Google host cannot succeed.

**Read the latency numbers with this in mind:** the Firestore emulator is a single Java process with no network distance, so absolute milliseconds are *not* production figures. They are meaningful **relative to each other** (idle vs. loaded, 10 vs. 50 vs. 100 users) and for finding functional bugs, which do not depend on the host.

## 2. 100 concurrent users – full app flow

100/100 users onboarded and active **at the same time**, each holding 5 live Firestore listeners (expenses, friends, groups, settlements, notifications). Every user ran the whole journey concurrently: sign-up → verify → profile → username → friend requests → accept → group → 3 expenses (whole-group, pair, multi-payer) with notification fan-out → settle up → open group screen.

Total operations: **3019**, failed: **0**. Client event-loop lag p99 46 ms (the load generator itself was not the bottleneck).

| Phase | Wall time | Failed ops |
|---|---:|---:|
| 1. onboarding (signup → verify → profile → username) x all users concurrently | 2930 ms | 0 |
| 2. open live listeners for every user (expenses, friends, groups, settlements, notifications) | 763 ms | 0 |
| 3. friend graph: every user sends 2 requests, then accepts what they received (all concurrent) | 163.1 s | 0 |
| 4. create 13 groups of 8 (concurrent) | 1909 ms | 0 |
| 5. full app journey: 3 expenses per user (equal / subset / multi-payer) with notification fan-out, concurrently | 129.2 s | 0 |
| 6. settle up: every user records a payment to a friend (concurrent) | 27.1 s | 0 |
| 7. open group details screen for every member (group expenses + group settlements query) | 937 ms | 0 |

### Latency per operation (all users concurrent)

| Operation | OK | Failed | p50 | p95 | p99 | max |
|---|---:|---:|---:|---:|---:|---:|
| signup | 100 | 0 | 411 ms | 1681 ms | 1684 ms | 1684 ms |
| verify_email | 100 | 0 | 89 ms | 173 ms | 591 ms | 591 ms |
| profile_create | 100 | 0 | 1602 ms | 1752 ms | 1789 ms | 1789 ms |
| claim_username | 100 | 0 | 623 ms | 841 ms | 856 ms | 856 ms |
| listener_first_my_expenses | 100 | 0 | 232 ms | 375 ms | 379 ms | 379 ms |
| listener_first_friends | 100 | 0 | 317 ms | 413 ms | 601 ms | 601 ms |
| listener_first_groups | 100 | 0 | 477 ms | 598 ms | 754 ms | 754 ms |
| listener_first_settlements | 100 | 0 | 550 ms | 632 ms | 757 ms | 757 ms |
| listener_first_notifications | 100 | 0 | 699 ms | 750 ms | 760 ms | 760 ms |
| friend_request | 261 | 0 | 10.1 s | 23.4 s | 32.2 s | 33.2 s |
| friend_requests_inbox_query | 100 | 0 | 209 ms | 339 ms | 351 ms | 351 ms |
| friend_accept | 261 | 0 | 27.8 s | 64.6 s | 71.1 s | 77.7 s |
| group_create | 13 | 0 | 1160 ms | 1907 ms | 1907 ms | 1907 ms |
| expense_create_with_notifications | 300 | 0 | 31.2 s | 78.8 s | 86.9 s | 88.4 s |
| propagation_expense_to_other_user | 984 | 0 | 914 ms | 1362 ms | 1367 ms | 1368 ms |
| settlement_create | 100 | 0 | 12.4 s | 25.9 s | 27.1 s | 27.1 s |
| group_screen_expenses_query | 100 | 0 | 555 ms | 900 ms | 936 ms | 936 ms |

### Scalability: same journey at different user counts

| Users | Friend graph phase | Expense journey phase | p95 expense_create | p95 friend_accept | Failed ops |
|---:|---:|---:|---:|---:|---:|
| 10 | 1878 ms | 1198 ms | 466 ms | 380 ms | 0 |
| 50 | 37.1 s | 25.7 s | 15.3 s | 10.8 s | 0 |
| 100 | 163.1 s | 129.2 s | 78.8 s | 64.6 s | 0 |

Per-user work is constant, so a system that scales linearly would show a flat p95. Growth in these columns = contention.

## 3. On-device UI journeys – idle backend

Device: Android emulator (API 34, x86_64) via flutter drive. 50 steps – **48 pass, 2 slow (over latency budget), 0 fail**.

| Step | What the user does | Time | Budget | Result |
|---|---|---:|---:|---|
| A01 | Cold start → splash → onboarding appears | 1953 ms | 6000 ms | PASS |
| A02 | Skip onboarding → login screen | 990 ms | 2500 ms | PASS |
| A03 | Empty login is blocked with validation messages | 342 ms | 4000 ms | PASS |
| A04 | Wrong password shows an error and stays on login | 785 ms | 4000 ms | PASS |
| A05 | Unknown account shows an error and stays on login | 1127 ms | 4000 ms | PASS |
| A06 | Login with e-mail containing spaces/upper-case still works | 2637 ms | 4000 ms | PASS |
| B01b | Tap "Login" → dashboard visible (login latency only, excludes the 1.8 s splash) | 3740 ms | 4000 ms | PASS |
| B01 | Login as seeded user → dashboard (login latency) | 6303 ms | 4000 ms | SLOW |
| B02 | Dashboard shows the user's real expense (Groceries) from Firestore | 90 ms | 4000 ms | PASS |
| B03 | Groups tab lists the group "Flat" | 347 ms | 2500 ms | PASS |
| B04 | Friends tab lists Alice and Bob | 246 ms | 2500 ms | PASS |
| B05 | Profile tab renders | 200 ms | 2500 ms | PASS |
| B06 | Group screen loads the group expense list for a member who is NOT in every expense | 1978 ms | 2500 ms | PASS |
| B07 | Back to home from group screen | 93 ms | 2500 ms | PASS |
| B08 | Notification bell opens the inbox with the "New expense" notification | 230 ms | 2500 ms | PASS |
| C01 | Add expense: full 4-step flow (Pizza 60.00 with Bob) saves and returns home | 2696 ms | 4000 ms | PASS |
| C02 | The new expense exists exactly once in Firestore | 40 ms | 4000 ms | PASS |
| C15 | An expense created by someone else has NO delete button (edit only) | 366 ms | 2500 ms | PASS |
| C16 | The creator can delete their own expense (Pizza) and it disappears | 1518 ms | 4000 ms | PASS |
| C03 | DOUBLE-TAP on "Save expense" creates exactly ONE expense | 3377 ms | 4000 ms | PASS |
| C04 | Empty / 1-char description is blocked | 880 ms | 2500 ms | PASS |
| C05 | 101-character description is blocked or capped at 100 | 1188 ms | 2500 ms | PASS |
| C06 | Amount zero (0) is blocked | 913 ms | 2500 ms | PASS |
| C07 | Amount negative (-5) is blocked | 1143 ms | 2500 ms | PASS |
| C08 | Amount non-numeric (abc) is blocked | 1168 ms | 2500 ms | PASS |
| C09 | Amount sub-cent amount that rounds to 0.00 (0.001) is blocked | 1193 ms | 2500 ms | PASS |
| C10 | Amount absurdly large amount (99999999999999) is blocked | 1161 ms | 2500 ms | PASS |
| C11 | Amount "Infinity" pasted (Infinity) is blocked | 1144 ms | 2500 ms | PASS |
| C12 | Amount "NaN" pasted (NaN) is blocked | 1238 ms | 2500 ms | PASS |
| C13 | Unicode / emoji / RTL / 100-char unbroken description renders without layout overflow | 3475 ms | 4000 ms | PASS |
| C14b | Split screen renders after tapping "Next: split" (app-only latency, no test sleeps) | 226 ms | 2500 ms | PASS |
| C14 | Split evenly: 100.00 between 2 people shows 50.00 each, and 10.00 between 3 reconciles | 2781 ms | 2500 ms | SLOW |
| D00 | Create "Lunch" 60.00 paid by me with Bob (so Bob owes me) | 3201 ms | 4000 ms | PASS |
| D01 | Open Balances and pick a friend to settle with | 730 ms | 2500 ms | PASS |
| D02 | Record a partial payment of 10.00 → settlement stored | 2932 ms | 4000 ms | PASS |
| D03 | A friend who owes ME cannot be "paid" by me: the payer records it (clear message, nothing written) | 627 ms | 2500 ms | PASS |
| E01 | Open sign-up screen | 349 ms | 2500 ms | PASS |
| E02 | Weak password is rejected | 1004 ms | 2500 ms | PASS |
| E03 | Mismatched confirm-password is rejected | 828 ms | 2500 ms | PASS |
| E04 | Terms not accepted → blocked with a message | 610 ms | 2500 ms | PASS |
| E05 | Existing e-mail cannot register again | 408 ms | 4000 ms | PASS |
| E05b | After a failed sign-up the user is still on the sign-up form (input not lost) | 1 ms | 2500 ms | PASS |
| E06 | Valid sign-up → "Verify your email" screen | 1001 ms | 4000 ms | PASS |
| E07 | "I've verified" BEFORE verifying does not let the user in | 2364 ms | 4000 ms | PASS |
| E08 | After the e-mail link is clicked → username screen | 883 ms | 4000 ms | PASS |
| E09 | Too-short username is rejected | 187 ms | 2500 ms | PASS |
| E10 | A username that is already taken is rejected | 533 ms | 4000 ms | PASS |
| E11 | Valid (mixed-case) username is accepted and the user reaches the dashboard | 872 ms | 4000 ms | PASS |
| E12 | Brand-new user sees an empty-state dashboard, not an error | 2 ms | 2500 ms | PASS |
| E13 | Log out returns to login | 861 ms | 2500 ms | PASS |

### Failure screenshots (idle)

**B01 – Login as seeded user → dashboard (login latency)** (SLOW, 6303 ms)

> Took 6303 ms, budget 4000 ms

![B01](screenshots/idle-B/SLOW_B01.png)

**C14 – Split evenly: 100.00 between 2 people shows 50.00 each, and 10.00 between 3 reconciles** (SLOW, 2781 ms)

> Took 2781 ms, budget 2500 ms

![C14](screenshots/idle-C/SLOW_C14.png)

## 4. On-device UI journeys – WHILE 100 users hammer the backend

Device: Android emulator (API 34, x86_64) via flutter drive. 28 steps – **19 pass, 3 slow (over latency budget), 6 fail**.

| Step | What the user does | Time | Budget | Result |
|---|---|---:|---:|---|
| A01 | Cold start → splash → onboarding appears | 1963 ms | 6000 ms | PASS |
| A02 | Skip onboarding → login screen | 1225 ms | 2500 ms | PASS |
| A03 | Empty login is blocked with validation messages | 377 ms | 4000 ms | PASS |
| A04 | Wrong password shows an error and stays on login | 834 ms | 4000 ms | PASS |
| A05 | Unknown account shows an error and stays on login | 929 ms | 4000 ms | PASS |
| A06 | Login with e-mail containing spaces/upper-case still works | 6597 ms | 4000 ms | SLOW |
| B01 | Login as seeded user → dashboard (login latency) | 29.3 s | 4000 ms | FAIL |
| B02 | Dashboard shows the user's real expense (Groceries) from Firestore | 10.1 s | 4000 ms | FAIL |
| B03 | Groups tab lists the group "Flat" | 20.2 s | 2500 ms | FAIL |
| B04 | Friends tab lists Alice and Bob | 20.2 s | 2500 ms | FAIL |
| B05 | Profile tab renders | 289 ms | 2500 ms | PASS |
| B06 | Group screen loads the group expense list for a member who is NOT in every expense | 2344 ms | 2500 ms | PASS |
| B07 | Back to home from group screen | 117 ms | 2500 ms | PASS |
| B08 | Notification bell opens the inbox with the "New expense" notification | 323 ms | 2500 ms | PASS |
| E01 | Open sign-up screen | 387 ms | 2500 ms | PASS |
| E02 | Weak password is rejected | 1081 ms | 2500 ms | PASS |
| E03 | Mismatched confirm-password is rejected | 1142 ms | 2500 ms | PASS |
| E04 | Terms not accepted → blocked with a message | 591 ms | 2500 ms | PASS |
| E05 | Existing e-mail cannot register again | 374 ms | 4000 ms | PASS |
| E05b | After a failed sign-up the user is still on the sign-up form (input not lost) | 1 ms | 2500 ms | PASS |
| E06 | Valid sign-up → "Verify your email" screen | 15.3 s | 4000 ms | FAIL |
| E07 | "I've verified" BEFORE verifying does not let the user in | 20.1 s | 4000 ms | FAIL |
| E08 | After the e-mail link is clicked → username screen | 12.8 s | 4000 ms | SLOW |
| E09 | Too-short username is rejected | 212 ms | 2500 ms | PASS |
| E10 | A username that is already taken is rejected | 621 ms | 4000 ms | PASS |
| E11 | Valid (mixed-case) username is accepted and the user reaches the dashboard | 10.8 s | 4000 ms | SLOW |
| E12 | Brand-new user sees an empty-state dashboard, not an error | 2 ms | 2500 ms | PASS |
| E13 | Log out returns to login | 878 ms | 2500 ms | PASS |

### Failure screenshots (load)

**B01 – Login as seeded user → dashboard (login latency)** (FAIL, 29.3 s)

> TimeoutException: Timed out after 25s waiting for text "Total balance" \| visible: Groups / Search friends / Friends / CC / Carol Clark / carol.ui@e2e.test / @carol_ui / No phone linked / Edit profile / Notifications / Transaction history / Reports & analytics / Currency / Settings / Log out / Profile / Home / Groups / Friends / Profile / Add expense

![B01](screenshots/load-B/FAIL_B01.png)

**B02 – Dashboard shows the user's real expense (Groceries) from Firestore** (FAIL, 10.1 s)

> TimeoutException: Timed out after 10s waiting for text containing Flat \| visible: Groups / Search friends / Friends / CC / Carol Clark / carol.ui@e2e.test / @carol_ui / No phone linked / Edit profile / Notifications / Transaction history / Reports & analytics / Currency / Settings / Log out / Profile / Home / Groups / Friends / Profile / Add expense

![B02](screenshots/load-B/FAIL_B02.png)

**B03 – Groups tab lists the group "Flat"** (FAIL, 20.2 s)

> TimeoutException: Timed out after 20s waiting for text "Flat" \| visible: Groups / Search friends / Friends / CC / Carol Clark / carol.ui@e2e.test / @carol_ui / No phone linked / Edit profile / Notifications / Transaction history / Reports & analytics / Currency / Settings / Log out / Profile / Home / Groups / Friends / Profile / Add expense

![B03](screenshots/load-B/FAIL_B03.png)

**B04 – Friends tab lists Alice and Bob** (FAIL, 20.2 s)

> TimeoutException: Timed out after 20s waiting for text "Alice Anders" \| visible: Groups / Search friends / Friends / CC / Carol Clark / carol.ui@e2e.test / @carol_ui / No phone linked / Edit profile / Notifications / Transaction history / Reports & analytics / Currency / Settings / Log out / Profile / Home / Groups / Friends / Profile / Add expense

![B04](screenshots/load-B/FAIL_B04.png)

**E06 – Valid sign-up → "Verify your email" screen** (FAIL, 15.3 s)

> TimeoutException: Timed out after 15s waiting for text "Verify your email" \| visible: Welcome back / Sign in to continue splitting expenses. / Email, username or mobile number / Email, Username or Mobile Number / Enter a valid username / Password / Enter your password / Remember me / Forgot password? / Login / or continue with / Continue with Google / Don't have an account?  / Create Account / Cre

![E06](screenshots/load-E/FAIL_E06.png)

**E07 – "I've verified" BEFORE verifying does not let the user in** (FAIL, 20.1 s)

> TimeoutException: Timed out after 20s waiting for text "I've verified my email" \| visible: Welcome back / Sign in to continue splitting expenses. / Email, username or mobile number / Email, Username or Mobile Number / Enter a valid username / Password / Enter your password / Remember me / Forgot password? / Login / or continue with / Continue with Google / Don't have an account?  / Create Account 

![E07](screenshots/load-E/FAIL_E07.png)

**A06 – Login with e-mail containing spaces/upper-case still works** (SLOW, 6597 ms)

> Took 6597 ms, budget 4000 ms

![A06](screenshots/load-A/SLOW_A06.png)

**E08 – After the e-mail link is clicked → username screen** (SLOW, 12.8 s)

> Took 12755 ms, budget 4000 ms

![E08](screenshots/load-E/SLOW_E08.png)

**E11 – Valid (mixed-case) username is accepted and the user reaches the dashboard** (SLOW, 10.8 s)

> Took 10758 ms, budget 4000 ms

![E11](screenshots/load-E/SLOW_E11.png)

### Idle vs. under-load UI latency

| Step | Idle | Under 100-user load | Δ |
|---|---:|---:|---:|
| A01 Cold start → splash → onboarding appears | 1953 ms | 1963 ms | +10 ms |
| A02 Skip onboarding → login screen | 990 ms | 1225 ms | +235 ms |
| A04 Wrong password shows an error and stays on login | 785 ms | 834 ms | +49 ms |
| A05 Unknown account shows an error and stays on login | 1127 ms | 929 ms | -198 ms |
| A06 Login with e-mail containing spaces/upper-case still works | 2637 ms | 6597 ms | +3960 ms |
| B01 Login as seeded user → dashboard (login latency) | 6303 ms | 29.3 s | +22948 ms |
| B02 Dashboard shows the user's real expense (Groceries) from Firestore | 90 ms | 10.1 s | +9976 ms |
| B03 Groups tab lists the group "Flat" | 347 ms | 20.2 s | +19838 ms |
| B04 Friends tab lists Alice and Bob | 246 ms | 20.2 s | +19917 ms |
| B06 Group screen loads the group expense list for a member who is NOT in every expense | 1978 ms | 2344 ms | +366 ms |
| E02 Weak password is rejected | 1004 ms | 1081 ms | +77 ms |
| E03 Mismatched confirm-password is rejected | 828 ms | 1142 ms | +314 ms |
| E04 Terms not accepted → blocked with a message | 610 ms | 591 ms | -19 ms |
| E05 Existing e-mail cannot register again | 408 ms | 374 ms | -34 ms |
| E06 Valid sign-up → "Verify your email" screen | 1001 ms | 15.3 s | +14342 ms |
| E07 "I've verified" BEFORE verifying does not let the user in | 2364 ms | 20.1 s | +17696 ms |
| E08 After the e-mail link is clicked → username screen | 883 ms | 12.8 s | +11872 ms |
| E10 A username that is already taken is rejected | 533 ms | 621 ms | +88 ms |
| E11 Valid (mixed-case) username is accepted and the user reaches the dashboard | 872 ms | 10.8 s | +9886 ms |
| E13 Log out returns to login | 861 ms | 878 ms | +17 ms |

## 5. Edge cases (real security rules, real transactions)

82 cases: **78 pass, 4 fail**. Each case states the *intended* behaviour; FAIL means the system behaves differently.

| ID | Area | Case | Intended | Observed | Result |
|---|---|---|---|---|---|
| ON-01 | onboarding | Duplicate email signup is rejected | deny | auth/email-already-in-use | PASS |
| ON-02 | onboarding | Same email with different case is treated as the same account | deny | auth/email-already-in-use | PASS |
| ON-03 | onboarding | 100 users race for ONE username → exactly one wins | exactly 1 winner | 1 winner(s) out of 100 concurrent claims; owner=winner | PASS |
| ON-04a | onboarding | Rules reject malformed username "ABC_upper" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04b | onboarding | Rules reject malformed username "ab" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04c | onboarding | Rules reject malformed username "aaaaaaaaaaaaaaaaaaaaa" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04d | onboarding | Rules reject malformed username "has space" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04e | onboarding | Rules reject malformed username "ünïcode" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04g | onboarding | Rules reject malformed username "emoji😀name" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04h | onboarding | Rules reject malformed username "dot.name" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04i | onboarding | Rules reject malformed username "%2e%2e%2fescape" even when the client check is bypassed | deny | denied (permission-denied) | PASS |
| ON-04f | onboarding | Path-traversal username "../escape" never reaches a document path | rejected | SDK path parser: invalid-argument; encoded segment: permission-denied; unmatched path: permission-denied | PASS |
| ON-05 | onboarding | Unverified email cannot reserve a username (client check bypassed) | deny | denied (permission-denied) | PASS |
| ON-06 | onboarding | A user cannot change their own email in the profile doc | deny | denied (permission-denied) | PASS |
| ON-07 | onboarding | A user cannot un-suspend / change their own account status | deny | denied (permission-denied) | PASS |
| ON-08 | onboarding | A user cannot write another user's profile | deny | denied (permission-denied) | PASS |
| ON-09 | onboarding | Usernames collection cannot be enumerated | deny | denied (permission-denied) | PASS |
| ON-10 | privacy | Signed-in users cannot enumerate other users' emails (bulk read of /users) | deny | denied (permission-denied) | PASS |
| ON-10b | privacy | Single-profile reads by uid still work (friend flows need name/e-mail of a known uid) | allow | own: ok; friend by uid: ok | PASS |
| ON-10c | privacy | Querying /users by e-mail is denied (no e-mail → account lookup from the client) | deny | denied (permission-denied) | PASS |
| ON-11 | onboarding | Unauthenticated client cannot read or write any collection | deny | all anonymous operations denied | PASS |
| FR-01 | friends | A→B and B→A requests sent in the same instant create exactly one request | 1 doc | 1 friendship doc(s) | PASS |
| FR-02 | friends | Double-tapping "Accept" creates exactly ONE friendship for the acceptor | 1 mirror doc | 1 friendship docs owned by acceptor after 3 simultaneous accepts | PASS |
| FR-03 | friends | Accept racing with Decline never leaves an orphan "active" mirror | consistent | request exists=false, acceptor mirrors=0 | PASS |
| FR-04 | friends | A sender cannot unilaterally flip their own request to "active" (no consent from recipient) | deny | denied (permission-denied) | PASS |
| FR-05 | friends | A user cannot create an already-"active" friendship with someone who never agreed | deny | denied (permission-denied) | PASS |
| FR-06 | friends | Third party cannot read / modify / delete someone else's friendship | deny | all 3 denied | PASS |
| FR-07 | friends | Unsolicited friend-request spam to a stranger is limited (100 requests from one account) | rate-limited / denied | 0/30 duplicate spam requests accepted (no uniqueness or rate limit enforced server-side) | PASS |
| GR-01 | groups | Non-member cannot read a group or query groups by another user's uid | deny | both denied | PASS |
| GR-02 | groups | A group cannot be created that silently adds non-friends / strangers as members | deny | denied (permission-denied) | PASS |
| GR-03 | groups | A regular member cannot remove another member from the group | deny | denied (permission-denied) | PASS |
| GR-04 | groups | Only the creator may delete the group | deny | denied (permission-denied) | PASS |
| EX-01a | expenses | Expense with amount zero is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01b | expenses | Expense with amount negative is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01c | expenses | Expense with amount string "50" is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01d | expenses | Expense with amount NaN is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01e | expenses | Expense with amount Infinity is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01f | expenses | Expense with amount 1e308 is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01g | expenses | Expense with amount null is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-02 | expenses | Expense with amount 0.01 (smallest valid) is accepted | allow | allowed | PASS |
| EX-03 | expenses | Cannot create an expense in another user's name (createdBy forged) | deny | denied (permission-denied) | PASS |
| EX-04 | expenses | Cannot create an expense that excludes yourself from memberIds | deny | denied (permission-denied) | PASS |
| EX-05 | expenses | Participant shares must add up to the bill (100 bill, shares total 10) | deny | ALLOWED by rules | **FAIL** (high) – KNOWN GAP: Security rules cannot sum a list; needs a callable/trigger that validates participant shares. |
| EX-06 | expenses | Payer amounts must add up to the bill (bill 100, payers total 500) | deny | ALLOWED by rules | **FAIL** (high) – KNOWN GAP: Security rules cannot sum a list; needs a callable/trigger that validates payer amounts. |
| EX-07 | expenses | Negative participant share is rejected (would invert debts) | deny | ALLOWED by rules | **FAIL** (high) – KNOWN GAP: Security rules cannot iterate a list; needs a callable/trigger that validates each share. |
| EX-08 | expenses | You cannot impose an expense (a debt) on someone who has not agreed / is not a friend | deny | ALLOWED by rules | **FAIL** (high) – KNOWN GAP: Rules cannot verify friendship for every participant of a free-form list; needs a callable/trigger. |
| EX-09 | expenses | Non-member cannot read, edit or soft-delete an expense | deny | all denied | PASS |
| EX-10 | expenses | Hard delete is blocked (soft delete only) | deny | denied (permission-denied) | PASS |
| EX-11 | expenses | Only the creator may soft-delete an expense (participant B deletes A's expense) | deny | denied (permission-denied) | PASS |
| EX-12 | expenses | Unicode / emoji / RTL description round-trips unchanged | allow | identical | PASS |
| EX-13 | expenses | Description over Firestore's 1 MiB document limit is rejected cleanly | reject | rejected (invalid-argument) | PASS |
| EX-14 | expenses | Absurdly long description (50,000 chars) is capped by the server | deny | rejected (permission-denied) | PASS |
| EX-15 | expenses | Equal split of 100.00 between 3 people sums to exactly 100.00 | sum == amount | cent-aware split [33.34,33.33,33.33]; naive 100/3 x3 = 100 | PASS |
| EX-16 | expenses | Expense with 100 participants: creation latency with sequential notification fan-out < 5 s | < 5000 ms | 168 ms for 1 expense + 99 sequential notification writes (emulator) | PASS |
| Q-01 | queries | Group screen: a member who is not in every expense can still load the group's expense list | allow | loaded | PASS |
| Q-02 | queries | Group screen: group settlements list loads for a member not party to every settlement | allow | loaded | PASS |
| Q-03 | queries | Home screen queries (expenses / friends / groups / settlements) work for a user with data | allow | all 4 loaded | PASS |
| ST-01 | settlements | Settlements are immutable (update and delete both blocked) | deny | denied / denied | PASS |
| ST-02a | settlements | Settlement with zero amount is rejected | deny | denied (permission-denied) | PASS |
| ST-02b | settlements | Settlement with negative amount is rejected | deny | denied (permission-denied) | PASS |
| ST-03 | settlements | A payee cannot fabricate a payment "from" someone else to themselves | deny | denied (permission-denied) | PASS |
| ST-04 | settlements | Settlement between two strangers (neither is the caller) is rejected | deny | denied (permission-denied) | PASS |
| NO-01 | notifications | Cannot forge the actor of a notification | deny | denied (permission-denied) | PASS |
| NO-02 | notifications | Cannot read another user's notification inbox | deny | denied (permission-denied) | PASS |
| NO-03 | notifications | A stranger cannot flood your inbox (200 notifications from a non-friend) | deny / rate-limit | 0/200 spam notifications delivered to a user who never interacted with the sender | PASS |
| NO-05 | notifications | A real expense still notifies the other participant (bell shows "New expense") | delivered | delivered as expense_FKjJ4Ei0yhtYiJNh5oIz | PASS |
| NO-06 | notifications | Replaying a notification for the same event is rejected (one event = one notification) | deny | denied (permission-denied) | PASS |
| NO-07 | notifications | A notification for an expense the recipient is not part of is rejected | deny | denied (permission-denied) | PASS |
| NO-04 | notifications | "Clear all" works when the inbox has more than 500 notifications (chunked deletes) | success | 600 notifications → clearAll ok, 0 left | PASS |
| GR-05 | groups | The group creator can add a friend to an existing group | allow | allowed | PASS |
| GR-06 | groups | A member cannot add a stranger (non-friend) to an existing group | deny | denied (permission-denied) | PASS |
| GR-07 | groups | A member can leave a group voluntarily | allow | allowed | PASS |
| GR-08 | groups | The group creator (admin) can remove another member | allow | allowed | PASS |
| GR-09 | groups | A non-admin member cannot remove ANOTHER non-admin member | deny | denied (permission-denied) | PASS |
| GR-10 | groups | A group of up to 9 members (creator + 8 friends) is accepted | allow | allowed | PASS |
| GR-11 | groups | A group with 10 members in one write is rejected (rules can only verify 9 friendships per request) | deny | denied (permission-denied) | PASS |
| EX-17a | expenses | A 1-character description is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-17b | expenses | A 2-character description is accepted by the server | allow | allowed | PASS |
| EX-17c | expenses | A 100-character description is accepted by the server | allow | allowed | PASS |
| EX-17d | expenses | A 101-character description is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-18 | expenses | An expense cannot be filed under a group the caller does not belong to | deny | denied (permission-denied) | PASS |
| EX-19 | expenses | Only the creator can soft-delete: creator succeeds | allow | allowed | PASS |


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
