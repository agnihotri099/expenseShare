# ExpenseShare — UI Specifications

Design source: `DESIGN.md` (Anuyog). Tokens live in `lib/core/theme.dart`; shared widgets in `lib/widgets/app_widgets.dart`.

**Tokens:** Primary `#3266B2`, Accent `#3158A8`, Cyan `#36C5F3`, Light `#96C4E9`, Ink `#142235`, Slate `#526477`, Mist `#F3F7FB`, Border `#DCE6EF`, Success `#10B981`, Warning `#F59E0B`, Danger `#EF4444`. Font Manrope. Radius 14 (inputs/buttons), 20 (cards). Min touch target 48–56 px. Body padding 20–24 px.

**Global state patterns**
- **Loading:** pulsing `SkeletonList` (≈600 ms simulated). **Empty:** `StateMessage` icon + title + message + CTA. **Error:** `StateMessage` (danger) with *Retry*. Provided by `AsyncList<T>`.
- **Validation:** inline on interaction (`AutovalidateMode.onUserInteraction`), red border + message; submit buttons show spinner and block double-taps. Server/business errors use `showToast(error: true)`.

## Navigation map

```
Splash ─► Onboarding ─► Login ─┬─► Signup ─► Home
                               ├─► Forgot password
                               └─► Home (shell: Home | Groups | Friends | Profile)

Home tab ── Notifications · Settle up · Balances · Reports · Transaction history · Expense details
Groups tab ─ Create group · Group details ─┬─ Group members ─ Add friend
                                           ├─ Add expense · Settle up · Balances · Expense details
Friends tab ─ Add friend · Settle up (friend)
Profile tab ─ Notifications · History · Reports · Currency · Settings (─► Change password) · Log out
Add expense ─► Select participants ─► Expense splitting ─► (save) back to Home
FAB (Home/Groups/Friends) ─► Add expense
```
Routes: `lib/core/routes.dart`. Back navigation is the default stack pop; Login/Signup success clears the stack.

## Screen specifications

| # | Screen (file) | Layout / header / navigation | Components & actions | Data | Loading / Empty / Error | Validation |
|---|---|---|---|---|---|---|
| 1 | **Splash** (`splash_screen`) | Centered column over gradient backdrop; no header; auto-navigates to Onboarding after ~2.4 s | Brand mark, name, tagline, spinner; scale+fade animation | App name | Spinner is the loading state; N/A empty; N/A error | — |
| 2 | **Onboarding** | Full-screen `PageView`, *Skip* top-right, dots + CTA bottom | 4 slides (icon hero, title, text); Next / Get Started | Static copy | N/A | — |
| 3 | **Login** | Scrollable form, max-width 440, brand mark header | Email, password (toggle), remember me, Forgot link, Sign in, Google, Sign up link | Credentials | Button spinner; error → toast | Email format; password required |
| 4 | **Signup** | AppBar back; scrollable form | Name, email, password + strength meter, confirm, terms, Create account | Profile fields | Button spinner; error → toast | Name ≥2; email; password ≥8 + uppercase + digit; match; terms required |
| 5 | **Forgot password** | AppBar back; form → confirmation state | Email, Send link; then Back to sign in + Resend (30 s cooldown) | Email | Button spinner; confirmation is success state | Email format |
| 6 | **Home dashboard** (`home_screen`) | Shell with `NavigationBar` (4 tabs) + extended FAB; greeting header, bell with badge | Gradient balance card (total, owe, owed), quick actions (Settle/Balances/Reports), recent activity list; pull-to-refresh | Net balance, recent 4 expenses | Skeleton / empty via no-activity list / retry on refresh | — |
| 7 | **Friends list** (`friends_screens`) | Tab; AppBar + add-friend action; search | Search, friend rows with balance, tap → Settle up | Name, email, balance | Skeleton / "No friends yet" CTA / retry; "No matches" for search | — |
| 8 | **Add friend** | AppBar back; form | Name, email, invite switch, Add | Contact | Button spinner | Name ≥2; email; duplicate email → toast |
| 9 | **Groups list** (`groups_screens`) | Tab; AppBar + create action | Group cards (icon by type, member count, balance) | Name, type, members, balance | Skeleton / "No groups yet" CTA / retry | — |
| 10 | **Create group** | AppBar back; scroll form | Name, type chips, member checklist, Create | Friends list | Button spinner | Name 2–50 chars; ≥1 member |
| 11 | **Group details** | AppBar with members action + overflow (Leave); FAB | Gradient balance header, Settle up / Balances, expense list | Group balance, expenses | Empty text when no expenses | Leave blocked until settled (confirm dialog) |
| 12 | **Group members** | AppBar + add action | Member rows, role badge, balance, menu (Make admin / Remove) | Members | — | Admin-only actions (documented rule) |
| 13 | **Add expense** (`expense_screens`) | AppBar back; scroll form | Description, amount, date picker, category chips, payer dropdown, Next | Draft | — | Desc 2–100; amount > 0; date ≤ today |
| 14 | **Select participants** | AppBar back; search, selected chips, checklist, sticky CTA | You (locked), friends, Next (n) | Friends | "No matches" | ≥2 participants (button disabled) |
| 15 | **Expense splitting** | AppBar back; summary card, mode segments, per-person rows, sticky Save | Equal / Exact / % / Shares; live amounts | Draft + computed shares | Save spinner | Exact sums to bill; % sums to 100; shares > 0; largest-remainder rounding so cents always add up |
| 16 | **Expense details** | AppBar with edit/delete | Category hero, amount, payer, split breakdown, receipt placeholder | Expense | — | Delete confirm dialog (balances recalculated) |
| 17 | **Balances** (`money_screens`) | AppBar back; summary cards + filter chips | Owe / owed totals, filtered list → Settle up | Friend balances | Skeleton / "All settled up" / retry; "Nothing here" for filters | — |
| 18 | **Settle up** | AppBar back; summary card, amount, method | Direction avatars, amount (partial allowed), method chips, Record payment | Person + balance | Button spinner | Amount > 0; ≤ outstanding; blocked when already settled |
| 19 | **Transaction history** (`activity_screens`) | AppBar back; filter chips; date-grouped list | Rows → Expense details | Expenses | Skeleton / empty / retry; "No settlements yet" | — |
| 20 | **Notifications** | AppBar + Clear all; All/Unread chips | Typed icon rows, unread dot | Notifications | Skeleton / "All caught up" / "No unread" / retry | — |
| 21 | **Profile** (`account_screens`) | Tab; avatar card with stats, menu cards | Links to Notifications, History, Reports, Currency, Settings; Log out | User | — | — |
| 22 | **Settings** | AppBar back; grouped cards | Notification switches, theme segments, biometric, change password, delete account (dialog) | Preferences | — | Delete requires confirmation |
| 23 | **Currency settings** | AppBar + refresh; radio list | Primary currency, multi-currency, auto-rates, Save | Currencies | Toast on refresh | — |
| 24 | **Reports & analytics** | AppBar + export; period chips | Stat cards, weekly bar chart, category breakdown | Totals | Static demo data | — |

## Reusable component inventory (`lib/widgets/app_widgets.dart`, `lib/core/`)

| Component | Purpose / variants |
|---|---|
| `PrimaryButton` | Gradient CTA, loading spinner, optional icon, `danger` variant, disabled at 50 % |
| `SecondaryButton` | Outlined action |
| `AppTextField` | Labeled filled input with prefix/suffix, validation, read-only/tap mode |
| `AppCard` | Surface card (soft shadow) or gradient hero card; tappable |
| `AppAvatar` | Initials avatar, size + palette from name |
| `StatusBadge` | Pill label (e.g. Admin) |
| `BalanceText` | Green "owes you" / red "you owe" / "settled up" amount |
| `SectionHeader` | Title with optional action link |
| `ListRow` | Leading + title/subtitle + trailing row |
| `IconTile` | Tinted rounded icon container |
| `StateMessage` | Empty / error placeholder with CTA |
| `SkeletonList` | Animated loading placeholder |
| `AsyncList<T>` | Loading → error(retry) → empty → data wrapper |
| `ScreenBar` | Standard AppBar |
| `showToast` | Success/error snackbar |
| `Validators` | `required`, `email`, `password`, `amount` |
| `BrandMark`, `AuthBackdrop`, `FormScroll` (`core/auth_widgets.dart`) | Logo, gradient backdrop, overflow-safe centered form scroll |
| `AppColors`, `AppGradients`, `AppShadows`, `AppText`, `money()` (`core/theme.dart`) | Design tokens and currency formatting |

## Notes
- Data is mocked in `lib/models/mock_data.dart`; no backend yet (Firebase planned per PRD).
- `test/widget_test.dart` renders every route at 320×568 and 412×915 and fails on any layout overflow.
