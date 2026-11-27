# ExpenseShare

Flutter expense-sharing application backed by Firebase.

## Auth identifiers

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

### Google-registered accounts

Accounts created with Google Sign-In (a `google.com` provider and no `password` provider) can only sign in with Google:

- `resolveLoginIdentifier` rejects password login for these accounts, whether the user types an email, username or phone number.
- `checkPasswordResetAllowed` blocks password-reset emails for them.
- Settings hides "Change password" for them.

Firebase's email-enumeration protection hides sign-in providers from clients, so these checks must run on the server.

If the functions can't be reached, email login falls back to plain Firebase Auth. These are app-level checks: someone calling the Firebase Auth REST API directly can still bypass them. To block that, upgrade to Identity Platform and add a `beforeUserSignedIn` blocking function.

### Friend search

`searchUsers` (authenticated, rate-limited per user) matches users in three ways:

- by username prefix
- by exact email
- by exact verified mobile number, using Firebase Auth's verified number rather than the client-writable `users.phone` field

### Onboarding

Any signed-in user without a username is sent to `/setup-profile`. The username is required there; the mobile number is optional and can be skipped.

## Run the app

```sh
flutter pub get
flutter run
```
