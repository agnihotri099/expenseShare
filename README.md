# ExpenseShare

A Flutter app for splitting shared expenses with friends and groups, backed by Firebase.

**[Download the app releases](https://drive.google.com/drive/folders/1WpnFtYvpud3VFNTWs3BA-DxCi-p_Q6Pg?usp=drive_link)**

## Download

All builds are in the [releases folder on Google Drive](https://drive.google.com/drive/folders/1WpnFtYvpud3VFNTWs3BA-DxCi-p_Q6Pg?usp=drive_link).

| Version | Notes |
|---|---|
| `1.1.0+2` | Latest |
| `1.0.0+1` | First release |

Open the folder for the version you want. To install an APK on Android, open the downloaded file and allow installation from unknown sources when asked.

## Features

- Sign in with email, username, mobile number or Google, with email verification and password reset
- Friends, with search by username, email or verified mobile number
- Groups (Trip, Home, Couple, Other), each with its own currency: USD, EUR, GBP, INR, AUD, JPY
- Expenses with categories, multiple payers and four split modes: equal, exact, percentage, shares
- Balances and settle up, including partial payments (Cash, UPI, Bank transfer, PayPal)
- Transaction history, reports and in-app notifications
- Light, dark and system themes

Settling up records a payment; the app does not move money.

## Screenshots

The images are rendered from the app's screens with demo data, so fonts may differ slightly on a device.

### Getting started

<table>
  <tr><th>Onboarding</th><th>Login</th><th>Sign up</th><th>Reset password</th></tr>
  <tr><td><img src="docs/screenshots/onboarding.png" width="200" alt="Onboarding"></td><td><img src="docs/screenshots/login.png" width="200" alt="Login"></td><td><img src="docs/screenshots/screen_signup.png" width="200" alt="Sign up"></td><td><img src="docs/screenshots/screen_forgot.png" width="200" alt="Reset password"></td></tr>
</table>

### Main tabs

<table>
  <tr><th>Home</th><th>Groups</th><th>Friends</th><th>Profile</th></tr>
  <tr><td><img src="docs/screenshots/home_data.png" width="200" alt="Home"></td><td><img src="docs/screenshots/tab_groups.png" width="200" alt="Groups"></td><td><img src="docs/screenshots/tab_friends.png" width="200" alt="Friends"></td><td><img src="docs/screenshots/tab_profile.png" width="200" alt="Profile"></td></tr>
</table>

### Expenses and settlements

<table>
  <tr><th>Create group</th><th>Add expense</th><th>Balances</th><th>Settle up</th></tr>
  <tr><td><img src="docs/screenshots/screen_creategroup.png" width="200" alt="Create group"></td><td><img src="docs/screenshots/screen_addexpense.png" width="200" alt="Add expense"></td><td><img src="docs/screenshots/screen_balances.png" width="200" alt="Balances"></td><td><img src="docs/screenshots/screen_settleup.png" width="200" alt="Settle up"></td></tr>
  <tr><th>History</th><th>Settings</th></tr>
  <tr><td><img src="docs/screenshots/screen_history.png" width="200" alt="History"></td><td><img src="docs/screenshots/screen_settings.png" width="200" alt="Settings"></td></tr>
</table>

### Dark mode

<table>
  <tr><th>Home</th><th>Groups</th><th>Balances</th><th>Settle up</th></tr>
  <tr><td><img src="docs/screenshots/dark_home.png" width="200" alt="Home"></td><td><img src="docs/screenshots/dark_tab_groups.png" width="200" alt="Groups"></td><td><img src="docs/screenshots/dark_balances.png" width="200" alt="Balances"></td><td><img src="docs/screenshots/dark_settleup.png" width="200" alt="Settle up"></td></tr>
</table>

## App flow

### Sign in

```mermaid
flowchart TD
    S[Splash] -->|Signed out| O[Onboarding]
    S -->|Signed in| C
    O --> L[Login]
    L <--> R[Sign up]
    L --> F[Forgot password]
    L --> C{Signed-in user}
    R --> C
    C -->|Email not verified| V[Verify email]
    V --> C
    C -->|No username| P[Set up profile]
    P --> H[Home]
    C -->|Ready| H
```

### Add an expense

```mermaid
flowchart LR
    H[Home or group] --> A[Description, amount, category]
    A --> B[Who paid]
    B --> C[Participants]
    C --> D[Split: equal, exact, %, shares]
    D --> E[Balances updated]
```

### Around the app

```mermaid
flowchart LR
    H[Home] --> G[Groups]
    H --> F[Friends]
    H --> B[Balances]
    H --> P[Profile]
    H --> N[Notifications]
    G --> CG[Create group]
    G --> GD[Group details]
    F --> AF[Add friend]
    B --> SU[Settle up]
    P --> TH[Transaction history]
    P --> RP[Reports]
    P --> CU[Currency]
    P --> ST[Settings]
```

## Tech stack

| Area | Used |
|---|---|
| App | Flutter, Dart `^3.14.0` |
| State | Riverpod |
| Backend | Firebase Authentication, Cloud Firestore, Cloud Functions |

## Run locally

```sh
git clone https://github.com/agnihotri099/expenseShare.git
cd expenseShare
flutter pub get
flutter run
```

To use your own Firebase project, run `flutterfire configure` and replace `android/app/google-services.json`. Also update `.firebaserc` with your project ID.

Build a release APK:

```sh
flutter build apk --release
```

## Firebase deployment

### Auth identifiers

Username selection during onboarding uses a Firestore transaction and works on the Spark plan. Deploy the Firestore rules before using it:

```sh
firebase deploy --only firestore:rules
```

Email/password sign-up and login work directly through Firebase Authentication. Username or phone number login needs the callable functions in `functions/`, because resolving those private identifiers to Firebase Auth accounts must happen on a trusted server. Deploy the functions before using those login methods:

```sh
npm --prefix functions install
firebase deploy --only functions
```

Cloud Functions deployment requires the Firebase project to use the Blaze plan. Phone OTP linking also requires enabling **Phone** as a Firebase Authentication provider.

#### Google-registered accounts

Accounts created with Google Sign-In (a `google.com` provider and no `password` provider) can only sign in with Google:

- `resolveLoginIdentifier` rejects password login for these accounts, whether the user types an email, username or phone number.
- `checkPasswordResetAllowed` blocks password-reset emails for them.
- Settings hides "Change password" for them.

Firebase's email-enumeration protection hides sign-in providers from clients, so these checks must run on the server.

If the functions can't be reached, email login falls back to plain Firebase Auth. These are app-level checks: someone calling the Firebase Auth REST API directly can still bypass them. To block that, upgrade to Identity Platform and add a `beforeUserSignedIn` blocking function.

#### Friend search

`searchUsers` (authenticated, rate-limited per user) matches users in three ways:

- by username prefix
- by exact email
- by exact verified mobile number, using Firebase Auth's verified number rather than the client-writable `users.phone` field

#### Onboarding

Any signed-in user without a username is sent to `/setup-profile`. The username is required there; the mobile number is optional and can be skipped.

### Email delivery

The functions that send verification and password reset emails need an SMTP secret and a sender address. Set both before deploying functions:

```sh
firebase functions:secrets:set SMTP_URL   # e.g. smtps://user:app-password@smtp.gmail.com:465
echo 'MAIL_FROM="ExpenseShare <you@yourdomain.com>"' > functions/.env
```

Without them, the app falls back to Firebase's built-in plain-link emails.

## Testing

```sh
flutter test
```

The end-to-end and load suite runs against Firebase emulators; see [e2e/README.md](e2e/README.md).

## Project structure

```
lib/
  core/        theme, routes, formatting
  models/      data models
  providers/   Riverpod providers
  screens/     UI
  services/    Firebase repositories
  widgets/     shared widgets
functions/     Cloud Functions
e2e/           end-to-end and load tests
```

## Not yet functional

- The notification, email digest, payment reminder and biometric switches in Settings are not saved.
- The report export button only shows a confirmation message.
- Delete account opens a dialog that can only be cancelled.
