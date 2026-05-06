# MoneyTracker — Setup Guide

## Prerequisites

- Flutter 3.41+ (already installed)
- Python 3.12+ (already installed)
- PostgreSQL 16+ — install from https://www.postgresql.org/download/windows/
- Android Studio — install from https://developer.android.com/studio
- Firebase project — create at https://console.firebase.google.com

---

## Step 1: Firebase Setup (Required for Auth)

1. Go to https://console.firebase.google.com
2. Create a new project: "MoneyTracker"
3. Enable **Google Sign-In**: Authentication > Sign-in method > Google
4. Add Android app:
   - Package name: `com.moneytracker.app`
   - Download `google-services.json`
   - Place it at: `mobile/android/app/google-services.json`
5. Generate service account key:
   - Project Settings > Service Accounts > Generate new private key
   - Save as `backend/firebase-credentials.json`
6. Run FlutterFire CLI:
   ```
   dart pub global activate flutterfire_cli
   cd mobile
   flutterfire configure --project=your-firebase-project-id
   ```

---

## Step 2: Backend Setup

```powershell
cd backend
.\setup_dev.ps1
```

Then edit `backend\.env` with:
- `DATABASE_URL` — your PostgreSQL connection string
- `FIREBASE_PROJECT_ID` — from Firebase project settings
- `SECRET_KEY` — run `python -c "import secrets; print(secrets.token_hex(32))"`
- `ENCRYPTION_KEY` — exactly 32 characters

Start PostgreSQL, create the database:
```sql
CREATE DATABASE money_tracker;
```

Start the backend:
```powershell
cd backend
.\venv\Scripts\Activate.ps1
uvicorn app.main:app --reload --port 8000
```

API docs: http://localhost:8000/docs

---

## Step 3: Flutter App Setup

```powershell
cd mobile
flutter pub get
```

Uncomment the Firebase initialization in `lib/main.dart`:
```dart
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
```

Run on Android emulator:
```powershell
flutter run
```

Run on Web (for testing without emulator):
```powershell
flutter run -d chrome
```

---

## Project Structure

```
MoneyTracker/
├── mobile/          Flutter app (Android + Web)
├── backend/         FastAPI Python backend
└── SETUP.md         This file
```

---

## Phase 1 Features (Built)

- Google Sign-In with Firebase Auth
- PIN lock screen (6-digit, stored securely in Android Keystore)
- Dashboard with balance, income/expense summary, spending chart
- Full transaction CRUD (manual entry)
- Account management (bank, credit card, cash, wallet)
- 21 default categories (expenses + income)
- Monthly reports with bar chart and category breakdown
- Offline-first local database (Isar, encrypted)
- FastAPI backend with PostgreSQL

## Coming Next (Phase 2)

- Gmail OAuth2 integration
- Bank email parser (HDFC, ICICI, SBI, Axis, Paytm, GPay)
- Android SMS auto-import
- ML auto-categorization
