# ExpenseShare – E2E regression & stress test report

Generated 2026-11-27T13:37:14.605Z from the JSON files in `e2e/results/`.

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

Total operations: **3110**, failed: **100**. Client event-loop lag p99 41 ms (the load generator itself was not the bottleneck).

| Phase | Wall time | Failed ops |
|---|---:|---:|
| 1. onboarding (signup → verify → profile → username) x all users concurrently | 2655 ms | 0 |
| 2. open live listeners for every user (expenses, friends, groups, settlements, notifications) | 716 ms | 0 |
| 3. friend graph: every user sends 2 requests, then accepts what they received (all concurrent) | 130.5 s | 0 |
| 4. create 10 groups of 10 (concurrent) | 1467 ms | 0 |
| 5. full app journey: 3 expenses per user (equal / subset / multi-payer) with notification fan-out, concurrently | 130.1 s | 0 |
| 6. settle up: every user records a payment to a friend (concurrent) | 24.0 s | 0 |
| 7. open group details screen for every member (group expenses + group settlements query) | 170 ms | 100 |

### Latency per operation (all users concurrent)

| Operation | OK | Failed | p50 | p95 | p99 | max |
|---|---:|---:|---:|---:|---:|---:|
| signup | 100 | 0 | 335 ms | 1525 ms | 1528 ms | 1528 ms |
| verify_email | 100 | 0 | 80 ms | 147 ms | 738 ms | 738 ms |
| profile_create | 100 | 0 | 1554 ms | 1634 ms | 1705 ms | 1705 ms |
| claim_username | 100 | 0 | 572 ms | 636 ms | 647 ms | 647 ms |
| listener_first_my_expenses | 100 | 0 | 212 ms | 360 ms | 364 ms | 364 ms |
| listener_first_friends | 100 | 0 | 309 ms | 397 ms | 568 ms | 568 ms |
| listener_first_groups | 100 | 0 | 453 ms | 564 ms | 706 ms | 706 ms |
| listener_first_settlements | 100 | 0 | 521 ms | 595 ms | 711 ms | 711 ms |
| listener_first_notifications | 100 | 0 | 655 ms | 705 ms | 712 ms | 712 ms |
| friend_request | 200 | 0 | 17.0 s | 42.7 s | 52.6 s | 53.3 s |
| friend_requests_inbox_query | 100 | 0 | 181 ms | 287 ms | 295 ms | 295 ms |
| friend_accept | 200 | 0 | 22.6 s | 59.3 s | 67.7 s | 68.3 s |
| group_create | 10 | 0 | 813 ms | 1465 ms | 1465 ms | 1465 ms |
| propagation_expense_to_other_user | 1200 | 0 | 623 ms | 867 ms | 916 ms | 1639 ms |
| expense_create_with_notifications | 300 | 0 | 37.5 s | 72.6 s | 119.0 s | 126.8 s |
| settlement_create | 100 | 0 | 23.8 s | 24.0 s | 24.0 s | 24.0 s |
| group_screen_expenses_query | 0 | 100 | – | – | – | – |

### Errors under load

| Error | Count |
|---|---:|
| `group_screen_expenses_query:permission-denied` | 100 |

### Scalability: same journey at different user counts

| Users | Friend graph phase | Expense journey phase | p95 expense_create | p95 friend_accept | Failed ops |
|---:|---:|---:|---:|---:|---:|
| 10 | 1538 ms | 1209 ms | 470 ms | 346 ms | 10 |
| 50 | 30.0 s | 25.4 s | 10.7 s | 9556 ms | 50 |
| 100 | 130.5 s | 130.1 s | 72.6 s | 59.3 s | 100 |

Per-user work is constant, so a system that scales linearly would show a flat p95. Growth in these columns = contention.

## 3. On-device UI journeys – idle backend

Device: Android emulator (API 34, x86_64) via flutter drive. 44 steps – **31 pass, 2 slow (over latency budget), 11 fail**.

| Step | What the user does | Time | Budget | Result |
|---|---|---:|---:|---|
| A01 | Cold start → splash → onboarding appears | 1861 ms | 6000 ms | PASS |
| A02 | Skip onboarding → login screen | 927 ms | 2500 ms | PASS |
| A03 | Empty login is blocked with validation messages | 332 ms | 4000 ms | PASS |
| A04 | Wrong password shows an error and stays on login | 480 ms | 4000 ms | PASS |
| A05 | Unknown account shows an error and stays on login | 1042 ms | 4000 ms | PASS |
| A06 | Login with e-mail containing spaces/upper-case still works | 3245 ms | 4000 ms | PASS |
| B01 | Login as seeded user → dashboard (login latency) | 6192 ms | 4000 ms | SLOW |
| B02 | Dashboard shows the user's real expense (Groceries) from Firestore | 74 ms | 4000 ms | PASS |
| B03 | Groups tab lists the group "Flat" | 248 ms | 2500 ms | PASS |
| B04 | Friends tab lists Alice and Bob | 247 ms | 2500 ms | PASS |
| B05 | Profile tab renders | 200 ms | 2500 ms | PASS |
| B06 | Group screen loads the group expense list for a member who is NOT in every expense | 1990 ms | 2500 ms | FAIL |
| B07 | Back to home from group screen | 85 ms | 2500 ms | PASS |
| B08 | Notification bell opens the inbox with the "New expense" notification | 239 ms | 2500 ms | PASS |
| C01 | Add expense: full 4-step flow (Pizza 60.00 with Bob) saves and returns home | 3635 ms | 4000 ms | PASS |
| C02 | The new expense exists exactly once in Firestore | 40 ms | 4000 ms | PASS |
| C03 | DOUBLE-TAP on "Save expense" creates exactly ONE expense | 3960 ms | 4000 ms | FAIL |
| C04 | Empty / 1-char description is blocked | 651 ms | 2500 ms | PASS |
| C05 | 101-character description is blocked or capped at 100 | 1025 ms | 2500 ms | PASS |
| C06 | Amount zero (0) is blocked | 929 ms | 2500 ms | PASS |
| C07 | Amount negative (-5) is blocked | 1036 ms | 2500 ms | PASS |
| C08 | Amount non-numeric (abc) is blocked | 1068 ms | 2500 ms | PASS |
| C09 | Amount sub-cent amount that rounds to 0.00 (0.001) is blocked | 1277 ms | 2500 ms | FAIL |
| C10 | Amount absurdly large amount (99999999999999) is blocked | 1104 ms | 2500 ms | FAIL |
| C11 | Amount "Infinity" pasted (Infinity) is blocked | 1067 ms | 2500 ms | FAIL |
| C12 | Amount "NaN" pasted (NaN) is blocked | 999 ms | 2500 ms | FAIL |
| C13 | Unicode / emoji / RTL / 100-char unbroken description renders without layout overflow | 3544 ms | 4000 ms | PASS |
| C14 | Split evenly: 100.00 between 2 people shows 50.00 each, and 10.00 between 3 reconciles | 3022 ms | 2500 ms | SLOW |
| D01 | Open Balances and pick a friend to settle with | 840 ms | 2500 ms | PASS |
| D02 | Record a partial payment of 10.00 → settlement stored | 2866 ms | 4000 ms | FAIL |
| E01 | Open sign-up screen | 394 ms | 2500 ms | PASS |
| E02 | Weak password is rejected | 1181 ms | 2500 ms | PASS |
| E03 | Mismatched confirm-password is rejected | 736 ms | 2500 ms | PASS |
| E04 | Terms not accepted → blocked with a message | 604 ms | 2500 ms | PASS |
| E05 | Existing e-mail cannot register again | 407 ms | 4000 ms | PASS |
| E05b | After a failed sign-up the user is still on the sign-up form (input not lost) | 1 ms | 2500 ms | PASS |
| E06 | Valid sign-up → "Verify your email" screen | 1031 ms | 4000 ms | PASS |
| E07 | "I've verified" BEFORE verifying does not let the user in | 2316 ms | 4000 ms | PASS |
| E08 | After the e-mail link is clicked → username screen | 884 ms | 4000 ms | PASS |
| E09 | Too-short username is rejected | 375 ms | 2500 ms | PASS |
| E10 | A username that is already taken is rejected | 8311 ms | 4000 ms | FAIL |
| E11 | Valid (mixed-case) username is accepted and the user reaches the dashboard | 30.4 s | 4000 ms | FAIL |
| E12 | Brand-new user sees an empty-state dashboard, not an error | 5 ms | 2500 ms | FAIL |
| E13 | Log out returns to login | 20.1 s | 2500 ms | FAIL |

### Failure screenshots (idle)

**B06 – Group screen loads the group expense list for a member who is NOT in every expense** (FAIL, 1990 ms)

> Expected: no matching candidates   Actual: _TypeWidgetFinder:<Found 1 widget with type "CircularProgressIndicator": [             CircularProgressIndicator(<indeterminate>, state: _CircularProgressIndicatorState#02d74(ticker active)), \| visible: CC / Good morning / Carol / Total balance / $30.00 / You owe overall / You owe / $30.00 / You are owed / $0.00 / Settle up / Balances / Reports / Recent a

![B06](screenshots/idle-B/FAIL_B06.png)

**C03 – DOUBLE-TAP on "Save expense" creates exactly ONE expense** (FAIL, 3960 ms)

> Expected: <1>   Actual: <2> double submit duplicated the expense \| visible: CC / Good morning / Carol / Total balance / +$45.00 / You are owed overall / You owe / $30.00 / You are owed / $75.00 / Settle up / Balances / Reports / Recent activity / See all / Double Tap Dinner / Friends · Today / owes you / $22.50 / Double Tap Dinner / Friends · Today / owes you / $22.50 / Pizza / Friends · Today

![C03](screenshots/idle-C/FAIL_C03.png)

**C09 – Amount sub-cent amount that rounds to 0.00 (0.001) is blocked** (FAIL, 1277 ms)

> Expected: no matching candidates   Actual: _TextWidgetFinder:<Found 1 widget with text "Who paid the full bill?": [             Text("Who paid the full bill?", inherit: true, color: Color(alpha: 1.0000, red: 0.3216, green: 0.3922, blue: 0.4667, colorSpace: ColorSpace.sRGB), family: Manrope, size: 14.0, weight: 400, dependencies: [DefaultSelectionStyle, DefaultTextStyle, MediaQuery]), \| visible: CC

![C09](screenshots/idle-C/FAIL_C09.png)

**C10 – Amount absurdly large amount (99999999999999) is blocked** (FAIL, 1104 ms)

> Expected: no matching candidates   Actual: _TextWidgetFinder:<Found 1 widget with text "Who paid the full bill?": [             Text("Who paid the full bill?", inherit: true, color: Color(alpha: 1.0000, red: 0.3216, green: 0.3922, blue: 0.4667, colorSpace: ColorSpace.sRGB), family: Manrope, size: 14.0, weight: 400, dependencies: [DefaultSelectionStyle, DefaultTextStyle, MediaQuery]), \| visible: CC

![C10](screenshots/idle-C/FAIL_C10.png)

**C11 – Amount "Infinity" pasted (Infinity) is blocked** (FAIL, 1067 ms)

> Flutter exception: Unsupported operation: Infinity or NaN toInt

![C11](screenshots/idle-C/FAIL_C11.png)

**C12 – Amount "NaN" pasted (NaN) is blocked** (FAIL, 999 ms)

> Flutter exception: Unsupported operation: Infinity or NaN toInt

![C12](screenshots/idle-C/FAIL_C12.png)

**D02 – Record a partial payment of 10.00 → settlement stored** (FAIL, 2866 ms)

> Expected: <1>   Actual: <0> UI said "Recorded" but no settlement document was written \| visible: CC / Good morning / Carol / Total balance / $30.00 / You owe overall / You owe / $30.00 / You are owed / $0.00 / Settle up / Balances / Reports / Recent activity / See all / Groceries / Flat · Today / you owe / $30.00 / Flat / 3 members · other / you owe / $30.00 / Groups / Search friends

![D02](screenshots/idle-D/FAIL_D02.png)

**E10 – A username that is already taken is rejected** (FAIL, 8311 ms)

> TimeoutException: Timed out after 8s waiting for text containing RegExp: pattern=already taken\|taken flags=i \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are saved in lowercase. / Continue / Use a different account

![E10](screenshots/idle-E/FAIL_E10.png)

**E11 – Valid (mixed-case) username is accepted and the user reaches the dashboard** (FAIL, 30.4 s)

> TimeoutException: Timed out after 15s waiting for text "Total balance" \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are saved in lowercase. / Continue / Use a different account

![E11](screenshots/idle-E/FAIL_E11.png)

**E12 – Brand-new user sees an empty-state dashboard, not an error** (FAIL, 5 ms)

> Expected: exactly one matching candidate   Actual: _TextWidgetFinder:<Found 0 widgets with text "No expenses yet": []>    Which: means none were found but one was expected \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are

![E12](screenshots/idle-E/FAIL_E12.png)

**E13 – Log out returns to login** (FAIL, 20.1 s)

> TimeoutException: Timed out after 20s waiting for text "Profile" \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are saved in lowercase. / Continue / Use a different account

![E13](screenshots/idle-E/FAIL_E13.png)

**B01 – Login as seeded user → dashboard (login latency)** (SLOW, 6192 ms)

> Took 6192 ms, budget 4000 ms

![B01](screenshots/idle-B/SLOW_B01.png)

**C14 – Split evenly: 100.00 between 2 people shows 50.00 each, and 10.00 between 3 reconciles** (SLOW, 3022 ms)

> Took 3022 ms, budget 2500 ms

![C14](screenshots/idle-C/SLOW_C14.png)

## 4. On-device UI journeys – WHILE 100 users hammer the backend

Device: Android emulator (API 34, x86_64) via flutter drive. 28 steps – **20 pass, 2 slow (over latency budget), 6 fail**.

| Step | What the user does | Time | Budget | Result |
|---|---|---:|---:|---|
| A01 | Cold start → splash → onboarding appears | 2140 ms | 6000 ms | PASS |
| A02 | Skip onboarding → login screen | 1529 ms | 2500 ms | PASS |
| A03 | Empty login is blocked with validation messages | 440 ms | 4000 ms | PASS |
| A04 | Wrong password shows an error and stays on login | 605 ms | 4000 ms | PASS |
| A05 | Unknown account shows an error and stays on login | 1350 ms | 4000 ms | PASS |
| A06 | Login with e-mail containing spaces/upper-case still works | 7050 ms | 4000 ms | SLOW |
| B01 | Login as seeded user → dashboard (login latency) | 28.7 s | 4000 ms | FAIL |
| B02 | Dashboard shows the user's real expense (Groceries) from Firestore | 10.1 s | 4000 ms | FAIL |
| B03 | Groups tab lists the group "Flat" | 8345 ms | 2500 ms | SLOW |
| B04 | Friends tab lists Alice and Bob | 247 ms | 2500 ms | PASS |
| B05 | Profile tab renders | 202 ms | 2500 ms | PASS |
| B06 | Group screen loads the group expense list for a member who is NOT in every expense | 2031 ms | 2500 ms | PASS |
| B07 | Back to home from group screen | 86 ms | 2500 ms | PASS |
| B08 | Notification bell opens the inbox with the "New expense" notification | 295 ms | 2500 ms | PASS |
| E01 | Open sign-up screen | 344 ms | 2500 ms | PASS |
| E02 | Weak password is rejected | 1137 ms | 2500 ms | PASS |
| E03 | Mismatched confirm-password is rejected | 1178 ms | 2500 ms | PASS |
| E04 | Terms not accepted → blocked with a message | 548 ms | 2500 ms | PASS |
| E05 | Existing e-mail cannot register again | 441 ms | 4000 ms | PASS |
| E05b | After a failed sign-up the user is still on the sign-up form (input not lost) | 1 ms | 2500 ms | PASS |
| E06 | Valid sign-up → "Verify your email" screen | 1787 ms | 4000 ms | PASS |
| E07 | "I've verified" BEFORE verifying does not let the user in | 2427 ms | 4000 ms | PASS |
| E08 | After the e-mail link is clicked → username screen | 897 ms | 4000 ms | PASS |
| E09 | Too-short username is rejected | 352 ms | 2500 ms | PASS |
| E10 | A username that is already taken is rejected | 8415 ms | 4000 ms | FAIL |
| E11 | Valid (mixed-case) username is accepted and the user reaches the dashboard | 30.2 s | 4000 ms | FAIL |
| E12 | Brand-new user sees an empty-state dashboard, not an error | 4 ms | 2500 ms | FAIL |
| E13 | Log out returns to login | 20.1 s | 2500 ms | FAIL |

### Failure screenshots (load)

**B01 – Login as seeded user → dashboard (login latency)** (FAIL, 28.7 s)

> TimeoutException: Timed out after 25s waiting for text "Total balance" \| visible: Welcome back / Sign in to continue splitting expenses. / Email, username or mobile number / Email, Username or Mobile Number / Password / Enter your password / Remember me / Forgot password? / or continue with / Continue with Google / Don't have an account?  / Create Account

![B01](screenshots/load-B/FAIL_B01.png)

**B02 – Dashboard shows the user's real expense (Groceries) from Firestore** (FAIL, 10.1 s)

> TimeoutException: Timed out after 10s waiting for text containing Flat \| visible: Welcome back / Sign in to continue splitting expenses. / Email, username or mobile number / Email, Username or Mobile Number / Password / Enter your password / Remember me / Forgot password? / or continue with / Continue with Google / Don't have an account?  / Create Account

![B02](screenshots/load-B/FAIL_B02.png)

**E10 – A username that is already taken is rejected** (FAIL, 8415 ms)

> TimeoutException: Timed out after 8s waiting for text containing RegExp: pattern=already taken\|taken flags=i \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are saved in lowercase. / Continue / Use a different account

![E10](screenshots/load-E/FAIL_E10.png)

**E11 – Valid (mixed-case) username is accepted and the user reaches the dashboard** (FAIL, 30.2 s)

> TimeoutException: Timed out after 15s waiting for text "Total balance" \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are saved in lowercase. / Continue / Use a different account

![E11](screenshots/load-E/FAIL_E11.png)

**E12 – Brand-new user sees an empty-state dashboard, not an error** (FAIL, 4 ms)

> Expected: exactly one matching candidate   Actual: _TextWidgetFinder:<Found 0 widgets with text "No expenses yet": []>    Which: means none were found but one was expected \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are

![E12](screenshots/load-E/FAIL_E12.png)

**E13 – Log out returns to login** (FAIL, 20.1 s)

> TimeoutException: Timed out after 20s waiting for text "Profile" \| visible: Choose a username / Your username is how friends find and add you on ExpenseShare. You need one to continue. / Username / e.g. alex_smith / Use 3–20 letters, numbers, dots, or underscores / Must be unique. Letters are saved in lowercase. / Continue / Use a different account

![E13](screenshots/load-E/FAIL_E13.png)

**A06 – Login with e-mail containing spaces/upper-case still works** (SLOW, 7050 ms)

> Took 7050 ms, budget 4000 ms

![A06](screenshots/load-A/SLOW_A06.png)

**B03 – Groups tab lists the group "Flat"** (SLOW, 8345 ms)

> Took 8345 ms, budget 2500 ms

![B03](screenshots/load-B/SLOW_B03.png)

### Idle vs. under-load UI latency

| Step | Idle | Under 100-user load | Δ |
|---|---:|---:|---:|
| A01 Cold start → splash → onboarding appears | 1861 ms | 2140 ms | +279 ms |
| A02 Skip onboarding → login screen | 927 ms | 1529 ms | +602 ms |
| A03 Empty login is blocked with validation messages | 332 ms | 440 ms | +108 ms |
| A04 Wrong password shows an error and stays on login | 480 ms | 605 ms | +125 ms |
| A05 Unknown account shows an error and stays on login | 1042 ms | 1350 ms | +308 ms |
| A06 Login with e-mail containing spaces/upper-case still works | 3245 ms | 7050 ms | +3805 ms |
| B01 Login as seeded user → dashboard (login latency) | 6192 ms | 28.7 s | +22534 ms |
| B02 Dashboard shows the user's real expense (Groceries) from Firestore | 74 ms | 10.1 s | +9985 ms |
| B03 Groups tab lists the group "Flat" | 248 ms | 8345 ms | +8097 ms |
| B06 Group screen loads the group expense list for a member who is NOT in every expense | 1990 ms | 2031 ms | +41 ms |
| E02 Weak password is rejected | 1181 ms | 1137 ms | -44 ms |
| E03 Mismatched confirm-password is rejected | 736 ms | 1178 ms | +442 ms |
| E04 Terms not accepted → blocked with a message | 604 ms | 548 ms | -56 ms |
| E05 Existing e-mail cannot register again | 407 ms | 441 ms | +34 ms |
| E06 Valid sign-up → "Verify your email" screen | 1031 ms | 1787 ms | +756 ms |
| E07 "I've verified" BEFORE verifying does not let the user in | 2316 ms | 2427 ms | +111 ms |
| E08 After the e-mail link is clicked → username screen | 884 ms | 897 ms | +13 ms |
| E10 A username that is already taken is rejected | 8311 ms | 8415 ms | +104 ms |
| E11 Valid (mixed-case) username is accepted and the user reaches the dashboard | 30.4 s | 30.2 s | -152 ms |
| E13 Log out returns to login | 20.1 s | 20.1 s | +1 ms |

## 5. Edge cases (real security rules, real transactions)

61 cases: **42 pass, 19 fail**. Each case states the *intended* behaviour; FAIL means the system behaves differently.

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
| ON-05 | onboarding | Unverified email cannot reserve a username (client check bypassed) | deny | denied (permission-denied) | PASS |
| ON-06 | onboarding | A user cannot change their own email in the profile doc | deny | denied (permission-denied) | PASS |
| ON-07 | onboarding | A user cannot un-suspend / change their own account status | deny | denied (permission-denied) | PASS |
| ON-08 | onboarding | A user cannot write another user's profile | deny | denied (permission-denied) | PASS |
| ON-09 | onboarding | Usernames collection cannot be enumerated | deny | denied (permission-denied) | PASS |
| ON-10 | privacy | Signed-in users cannot enumerate other users' emails (bulk read of /users) | deny | ALLOWED: returned 112 profiles incl. emails (documented as accepted trade-off in firestore.rules) | **FAIL** (medium) |
| ON-11 | onboarding | Unauthenticated client cannot read or write any collection | deny | all anonymous operations denied | PASS |
| FR-01 | friends | A→B and B→A requests sent in the same instant create exactly one request | 1 doc | 1 friendship doc(s) | PASS |
| FR-02 | friends | Double-tapping "Accept" creates exactly ONE friendship for the acceptor | 1 mirror doc | 3 friendship docs owned by acceptor after 3 simultaneous accepts | **FAIL** (medium) |
| FR-03 | friends | Accept racing with Decline never leaves an orphan "active" mirror | consistent | request exists=false, acceptor mirrors=0 | PASS |
| FR-04 | friends | A sender cannot unilaterally flip their own request to "active" (no consent from recipient) | deny | ALLOWED by rules | **FAIL** (high) |
| FR-05 | friends | A user cannot create an already-"active" friendship with someone who never agreed | deny | ALLOWED by rules | **FAIL** (high) |
| FR-06 | friends | Third party cannot read / modify / delete someone else's friendship | deny | all 3 denied | PASS |
| FR-07 | friends | Unsolicited friend-request spam to a stranger is limited (100 requests from one account) | rate-limited / denied | 30/30 duplicate spam requests accepted (no uniqueness or rate limit enforced server-side) | **FAIL** (low) |
| GR-01 | groups | Non-member cannot read a group or query groups by another user's uid | deny | both denied | PASS |
| GR-02 | groups | A group cannot be created that silently adds non-friends / strangers as members | deny | ALLOWED by rules | **FAIL** (medium) |
| GR-03 | groups | A regular member cannot remove another member from the group | deny | ALLOWED by rules | **FAIL** (medium) |
| GR-04 | groups | Only the creator may delete the group | deny | denied (permission-denied) | PASS |
| EX-01a | expenses | Expense with amount zero is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01b | expenses | Expense with amount negative is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01c | expenses | Expense with amount string "50" is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01d | expenses | Expense with amount NaN is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-01e | expenses | Expense with amount Infinity is rejected by the server | deny | ALLOWED by rules | **FAIL** (medium) |
| EX-01f | expenses | Expense with amount 1e308 is rejected by the server | deny | ALLOWED by rules | **FAIL** (medium) |
| EX-01g | expenses | Expense with amount null is rejected by the server | deny | denied (permission-denied) | PASS |
| EX-02 | expenses | Expense with amount 0.01 (smallest valid) is accepted | allow | allowed | PASS |
| EX-03 | expenses | Cannot create an expense in another user's name (createdBy forged) | deny | denied (permission-denied) | PASS |
| EX-04 | expenses | Cannot create an expense that excludes yourself from memberIds | deny | denied (permission-denied) | PASS |
| EX-05 | expenses | Participant shares must add up to the bill (100 bill, shares total 10) | deny | ALLOWED by rules | **FAIL** (high) |
| EX-06 | expenses | Payer amounts must add up to the bill (bill 100, payers total 500) | deny | ALLOWED by rules | **FAIL** (high) |
| EX-07 | expenses | Negative participant share is rejected (would invert debts) | deny | ALLOWED by rules | **FAIL** (high) |
| EX-08 | expenses | You cannot impose an expense (a debt) on someone who has not agreed / is not a friend | deny | ALLOWED by rules | **FAIL** (high) |
| EX-09 | expenses | Non-member cannot read, edit or soft-delete an expense | deny | all denied | PASS |
| EX-10 | expenses | Hard delete is blocked (soft delete only) | deny | denied (permission-denied) | PASS |
| EX-11 | expenses | Only the creator may soft-delete an expense (participant B deletes A's expense) | deny | ALLOWED by rules | **FAIL** (medium) |
| EX-12 | expenses | Unicode / emoji / RTL description round-trips unchanged | allow | identical | PASS |
| EX-13 | expenses | Description over Firestore's 1 MiB document limit is rejected cleanly | reject | rejected (invalid-argument) | PASS |
| EX-14 | expenses | Absurdly long description (50,000 chars) is capped by the server | deny | ALLOWED: no server-side length limit (UI also has none) | **FAIL** (low) |
| EX-15 | expenses | Equal split of 100.00 between 3 people sums to exactly 100.00 | sum == amount | cent-aware split [33.34,33.33,33.33]; naive 100/3 x3 = 100 | PASS |
| EX-16 | expenses | Expense with 100 participants: creation latency with sequential notification fan-out < 5 s | < 5000 ms | 234 ms for 1 expense + 99 sequential notification writes (emulator) | PASS |
| Q-01 | queries | Group screen: a member who is not in every expense can still load the group's expense list | allow | permission-denied — group screen will show an error for Carol (Watch: lib/services/expense_repository.dart watchGroupExpenses) | **FAIL** (critical) |
| Q-02 | queries | Group screen: group settlements list loads for a member not party to every settlement | allow | permission-denied (watchGroupSettlements) | **FAIL** (critical) |
| Q-03 | queries | Home screen queries (expenses / friends / groups / settlements) work for a user with data | allow | all 4 loaded | PASS |
| ST-01 | settlements | Settlements are immutable (update and delete both blocked) | deny | denied / denied | PASS |
| ST-02a | settlements | Settlement with zero amount is rejected | deny | denied (permission-denied) | PASS |
| ST-02b | settlements | Settlement with negative amount is rejected | deny | denied (permission-denied) | PASS |
| ST-03 | settlements | A payee cannot fabricate a payment "from" someone else to themselves | deny | ALLOWED by rules | **FAIL** (critical) |
| ST-04 | settlements | Settlement between two strangers (neither is the caller) is rejected | deny | denied (permission-denied) | PASS |
| NO-01 | notifications | Cannot forge the actor of a notification | deny | denied (permission-denied) | PASS |
| NO-02 | notifications | Cannot read another user's notification inbox | deny | denied (permission-denied) | PASS |
| NO-03 | notifications | A stranger cannot flood your inbox (200 notifications from a non-friend) | deny / rate-limit | 200/200 spam notifications delivered to a user who never interacted with the sender | **FAIL** (medium) |
| NO-04 | notifications | "Clear all" works when the inbox has more than 500 notifications (batch limit) | success | 600 notifications present; clearAll → ok | PASS |
