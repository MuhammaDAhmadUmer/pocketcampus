<p align="center">
  <img src="docs/icon.png" alt="PocketCampus icon" width="120" />
</p>

<h1 align="center">PocketCampus</h1>

<p align="center"><strong>Money and study, sorted.</strong></p>

<p align="center">
  A student money and study planner built with Flutter and Firebase.<br/>
  Track expenses in rupees, save toward goals, plan your study week and focus with a built-in Pomodoro timer.
</p>

## Screenshots

| Dashboard | Money | Goals | Study | Insights |
|---|---|---|---|---|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Money](docs/screenshots/money.png) | ![Goals](docs/screenshots/goals.png) | ![Study](docs/screenshots/study.png) | ![Insights](docs/screenshots/analytics.png) |

## Features

- **Expense tracking** — income and expenses in Rs., categories, search and filters; every transaction is editable
- **Monthly budget** — set your own budget and watch progress on the dashboard
- **Savings goals** — create goals, add money toward them and track progress bars
- **Study planner** — tasks with subjects, priorities and due dates
- **Pomodoro focus timer** — built-in focus sessions next to your planner
- **Insights** — last-7-days spending chart and category breakdown
- **Secure sign-in** — email/password and Google Sign-In
- **Real-time sync** — your data follows your account across devices, updating live
- **Polished Material 3 design** — light and dark themes, splash screen and welcome tour

## Download

The Android APK is available from the [Releases](../../releases) page of this repository.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Dart, Material 3 |
| Authentication | Firebase Authentication (email/password + Google Sign-In) |
| Database | Cloud Firestore with real-time snapshot streams |
| Security | Firestore rules — each user can only access their own data |
| Website | Static landing page in [`website/`](website/), deployed on Vercel |

## Architecture

PocketCampus is a single Flutter codebase backed entirely by Firebase — there is no custom server to run. The app listens to Firestore snapshot streams for the signed-in user's profile, transactions, goals and study tasks, so the dashboard, analytics and lists update the moment data changes. All data lives under `users/{uid}` in Firestore, and the included [`firestore.rules`](firestore.rules) restrict every read and write to the account owner.

## Getting started

### Prerequisites

- Flutter SDK (Dart `>=3.3.0`)
- Android Studio with an Android device or emulator
- A free Firebase project (Spark plan)

### 1. Firebase setup (once)

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com).
2. Add an Android app with package name `com.ahmad.pocket_campus` and download `google-services.json`.
3. Enable **Authentication → Email/Password** and **Google** sign-in providers.
4. Create a **Cloud Firestore** database and publish the included [`firestore.rules`](firestore.rules).
5. For Google Sign-In, add your debug SHA-1 fingerprint (Android Studio terminal: `cd android` then `.\gradlew signingReport`) under **Project settings → Your apps → Add fingerprint**, then re-download `google-services.json`.

Full step-by-step instructions are in [`FIREBASE_SETUP.txt`](FIREBASE_SETUP.txt).

### 2. Run the app

```bash
flutter pub get
flutter run
```

Place `google-services.json` in `android/app/` before running. App icon and splash resources are in [`android_res/`](android_res/) — copy them into `android/app/src/main/res/`.

## Author

**Muhammad Ahmad Umer** — BSCS student, Department of Computer Science, Islamia University of Bahawalpur.
