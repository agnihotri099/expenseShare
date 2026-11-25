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

## Run the app

```sh
flutter pub get
flutter run
```
