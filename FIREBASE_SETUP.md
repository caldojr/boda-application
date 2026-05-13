# Firebase Setup

This project is wired for Firebase Auth and Firestore for Android and web, and it prefers the generated `lib/firebase_options.dart` values.

## 1. Create the Firebase project

Create a Firebase project in the Firebase Console and enable:

- Authentication
- Cloud Firestore

For Authentication, enable the `Email/Password` sign-in provider.

## 2. Register the Android and web apps

Use these current Firebase app identifiers:

- Android application ID: `com.example.boda`
- Web app: use the existing Firebase web app in this project

If you want a production-ready Android ID later, update it before publishing.

## 3. Current status

This repo already contains:

- Android `google-services.json`
- Generated `lib/firebase_options.dart`

That means Android and web can initialize Firebase without passing `--dart-define` values.

## 4. When `--dart-define` is still useful

The app still supports manual `--dart-define` Firebase values as an override, but they are no longer required for Android or web.

## 5. Next Firebase checks

Before connecting forms, confirm these are enabled in the Firebase Console:

- Authentication with the `Email/Password` provider enabled
- Cloud Firestore database created

## 6. Basic Firestore rules

Use rules like these so signed-in users can access only their own profile and rider records:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }

    match /users/{userId}/riders/{riderId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```
