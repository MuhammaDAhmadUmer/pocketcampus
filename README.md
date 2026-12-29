<p align="center">
  <img src="website/assets/img/icon.png" alt="PocketCampus icon" width="120" />
</p>

<h1 align="center">PocketCampus</h1>

<p align="center"><strong>Split the kharcha in one tap. Money and study, sorted.</strong></p>

<p align="center">
  A money and study planner built with Flutter and Firebase — made for hostel life.<br/>
  One friend pays for the group, PocketCampus splits it instantly, everyone sees their share
  on their own phone and gets notified. Plus expense tracking in rupees, savings goals and a study planner.
</p>

## Screenshots

| Group Split | Notifications | Dashboard | Money | Study |
|---|---|---|---|---|
| ![Group Split](docs/screenshots/groups.png) | ![Notifications](docs/screenshots/notifications.png) | ![Dashboard](docs/screenshots/dashboard.png) | ![Money](docs/screenshots/money.png) | ![Study](docs/screenshots/study.png) |

## Features

- **Group Split** — built for hostel life: create a group for your room, roommates or family, invite members with a short code, and when one person pays for everyone, add the expense once and split it in a single tap. Every member sees their share on their own account — how much, for what, which day, who paid — then taps **I paid**, the payer confirms **Received**, and the who-owes-whom balance stays clear for the whole group
- **Notifications (v3.0.0)** — pop-up alerts when a split is added or a share is paid, plus an in-app notifications list with unread markers, swipe-to-delete and a pop-ups on/off switch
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

**[Download PocketCampus v3.0.0 (APK)](https://github.com/MuhammaDAhmadUmer/pocketcampus/releases/download/v3.0.0/app-release.apk)**

Older versions are on the [Releases](../../releases) page of this repository.

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Dart, Material 3 |
| Authentication | Firebase Authentication (email/password + Google Sign-In) |
| Database | Cloud Firestore with real-time snapshot streams |
| Notifications | Firebase Cloud Messaging, sent from a small serverless function in [`website/api/`](website/api/) |
| Security | Firestore rules — personal data is owner-only; group expenses are visible only to group members, and only the payer can confirm a share as received |
| Website | Static landing page in [`website/`](website/) (`index.html` + `assets/css/`, `assets/js/`, `assets/img/`), deployed on Vercel |

## Architecture

PocketCampus is a single Flutter codebase backed entirely by Firebase — there is no custom server to run. The app listens to Firestore snapshot streams for the signed-in user's profile, transactions, goals, study tasks and notifications, so the dashboard, analytics and lists update the moment data changes. Personal data lives under `users/{uid}`; shared groups live under `groups/{groupId}` with expenses in a subcollection, and members join through a short invite code (`groupCodes/{code}`). Push notifications are sent through a small serverless endpoint hosted with the website. The included [`firestore.rules`](firestore.rules) restrict personal data to the account owner, group data to group members, share-status changes to the share owner, and settlement confirmation to the person who paid.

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
