# Al-Nawawi School Management

A Flutter school management app with Firebase Authentication and Cloud
Firestore. It includes account registration/sign-in, password reset, a dashboard,
and per-account student and teacher records.

## Firebase setup

The project is configured for Firebase project `school-db-c567c`. The generated
`lib/firebase_options.dart` contains Android and Web options, and Android's
`google-services.json` is present. `main.dart` initializes Firebase once using
`DefaultFirebaseOptions.currentPlatform`.

1. In Firebase Console, enable **Email/Password** in Authentication and create
   a Cloud Firestore database if it has not already been created.
2. Deploy the checked-in rules to the existing database:
   `firebase deploy --only firestore:rules --project school-db-c567c`
3. If the generated options file or Android/Web platform options are missing,
   regenerate them for the existing project with:
   `flutterfire configure --project=school-db-c567c --platforms=android,web`
4. Run `flutter pub get`, then `flutter run`.

The app shows a Firebase setup error instead of opening an unauthenticated
dashboard if Firebase initialization fails.

## Firestore structure

- `users/{uid}`: `fullName`, `email`, and `registeredAt`.
- `students/{documentId}`: student ID, name, gender, age, class, phone, owner
  UID, and created/updated timestamps.
- `teachers/{documentId}`: teacher ID, name, email, phone, subject, owner UID,
  and created/updated timestamps.
- `attendance/{documentId}`: student ID/name, attendance date and status, owner
  UID, and created/updated timestamps.
- `fees/{documentId}`: student ID/name, amount, due date and payment status,
  owner UID, and created/updated timestamps.

All school-record queries are scoped to the signed-in user's UID. The rules in
`firestore.rules` enforce authentication, ownership, and expected record
fields; they do not provide role-based access between multiple administrators.
