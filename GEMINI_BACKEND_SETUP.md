# Gemini Backend Setup

This project now uses Firebase Cloud Functions so end users do not need to enter a Gemini API key in the app.

## What changed

- Flutter calls a callable backend function named `aiCopilotChat`
- The Gemini API key stays on the server
- Signed-in users can use AI directly from the product

## 1. Install Firebase CLI

```bash
npm install -g firebase-tools
firebase login
firebase use boda-a525d
```

## 2. Install function dependencies

From the project root:

```bash
cd functions
npm install
cd ..
```

## 3. Store the Gemini API key securely

Set the key as a Firebase secret:

```bash
firebase functions:secrets:set GEMINI_API_KEY
```

When prompted, paste your Gemini API key.

Important:
- Rotate the Gemini key you shared in chat before production use.
- Do not hardcode it in Flutter or in the repo.

## 4. Deploy the backend

```bash
firebase deploy --only functions
```

This deploys:
- `aiCopilotChat`

## 5. Update Flutter packages

```bash
flutter pub get
```

## 6. Run the app

```bash
flutter run
```

## Notes

- The callable function requires the user to be signed in.
- The function reads live Firestore data on the backend before asking Gemini.
- AI usage is logged to `aiDecisionLogs`.

## Official references

- Firebase callable functions: https://firebase.google.com/docs/functions/callable
- Firebase secret params: https://firebase.google.com/docs/reference/functions/firebase-functions.params
- Gemini API reference: https://ai.google.dev/api
