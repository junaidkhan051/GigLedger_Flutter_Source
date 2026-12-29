# GigLedger

**A Firebase-backed Flutter app for freelancers to manage clients, projects, billable time, invoices, payments, and business reports in one place.**

![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Provider](https://img.shields.io/badge/State-Provider-6C4AB6)
![Platforms](https://img.shields.io/badge/Configured-Android%20%7C%20iOS%20%7C%20Web-2E7D32)
![Status](https://img.shields.io/badge/Status-Active%20development-orange)

> **Repository status:** GigLedger is under active development. The application code and Firestore security rules are in this repository, but a live Firebase project, deployed rules/indexes, release signing, and store-ready builds must still be verified for each environment. See [Project status and limitations](#project-status-and-limitations).

## Table of contents

- [Overview](#overview)
- [Problem and solution](#problem-and-solution)
- [Features](#features)
- [Screenshots](#screenshots)
- [Technology stack](#technology-stack)
- [Architecture](#architecture)
- [Project structure](#project-structure)
- [Firestore data model](#firestore-data-model)
- [Authentication and security](#authentication-and-security)
- [Getting started](#getting-started)
- [Firebase setup](#firebase-setup)
- [Run, test, and build](#run-test-and-build)
- [Configuration notes](#configuration-notes)
- [Project status and limitations](#project-status-and-limitations)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [Author](#author)
- [License](#license)

## Overview

GigLedger helps a freelancer run the operational side of client work without spreading records across notes, spreadsheets, timers, and invoice documents. A verified user can maintain a client directory, organize projects, track billable and non-billable time, convert work into invoices, record full or partial payments, generate PDF invoices, and review earnings and outstanding balances.

The app is built with Flutter and uses Firebase Authentication plus Cloud Firestore. Each user's business data is isolated under that user's Firestore document, and the interface is organized into focused modules for authentication, dashboard, clients, projects, time tracking, invoices, payments, reports, profile, and settings.

## Problem and solution

Freelancers often lose billable time or delay invoicing because client details, project status, work sessions, invoice totals, and payment history are stored in different places. GigLedger connects those records:

1. Create a **client** with contact, category, currency, and hourly-rate details.
2. Create a **project** for that client with budget, rate, status, start date, and deadline.
3. Track work with a persistent **timer** or add a **manual time entry**.
4. Select unbilled time and/or manual line items to create an **invoice**.
5. Preview, print, or share the invoice as a **PDF**.
6. Record **payments** against the invoice and monitor the remaining balance.
7. Review totals and trends from the **dashboard and reports**.

Money is stored in integer minor units (for example, cents or paisa) in the main financial models to reduce floating-point rounding problems. Invoice documents also store client and freelancer snapshots so later profile edits do not rewrite the details shown on an already-created invoice.

## Features

### Authentication and account safety

- Email/password registration and sign-in with Firebase Authentication
- Email-verification gate before the main app and domain data are loaded
- Resend verification email, re-check verification status, and sign out from the verification screen
- Password-reset email flow
- Registration rollback if the Firestore profile cannot be created after the Auth account is created
- Repair path for an Auth account whose Firestore profile is missing
- Per-user data isolation in the app and Firestore rules

### Dashboard

- Currency-aware earnings, outstanding-balance, paid-invoice, and active-project summaries
- Quick actions for a new client, project, timer, and invoice
- Recent invoices, clients, projects, and time entries
- Earnings chart and responsive dashboard cards

### Clients

- Create, view, edit, search, filter, activate/deactivate, and delete clients when safe
- Contact details, company, category, address, country, currency, notes, and hourly rate
- Client categories: Agency, Startup, Enterprise, Individual, Non-Profit, and Other
- Duplicate email/phone checks in the client service
- Delete protection when related projects, invoices, or payments exist; deactivation is the safe alternative for historical records

### Projects

- Create and edit projects linked to a client
- Budget and hourly rate in minor units
- Currency, description, notes, start date, and deadline
- Statuses: Planned, In Progress, On Hold, Completed, and Cancelled
- Client/status filtering and project detail views
- Delete protection when time entries, invoices, or an active timer reference the project

### Time tracking

- One persistent active timer stored in Firestore
- Start, pause, resume, stop-and-save, and discard timer actions
- Timer recovery from stored timestamps after an app restart
- Manual time entries with project, description, date/time, rate, currency, and billable flag
- Today, this-week, month-billable, and tracked-earnings summaries
- Time-history filtering by project
- Protection against deleting a time entry that has already been invoiced

### Invoices and PDF documents

- Create invoices from manual line items and selected unbilled time entries
- Transaction-based invoice numbering using a per-user counter document
- Protection against invoicing the same time entry twice
- Tax percentage, discount, subtotal, total, amount paid, and balance calculations
- Client and freelancer snapshots stored on the invoice
- Draft editing/deletion, mark-as-sent flow, overdue calculation, and status filtering
- PDF generation with preview/print and share actions

### Payments

- Record full or partial payments against an invoice
- Payment date, method, reference, notes, amount, and currency
- Transaction-based balance/status update
- Protection against zero/negative payments and payments above the remaining balance
- Payments are treated as an immutable ledger in the current Firestore rules

### Reports, profile, and settings

- Total tracked time, billable utilization, and project completion rate
- Invoiced, collected, and outstanding totals grouped by currency
- Freelancer/business profile details
- Default currency, date format, and light/dark/system theme preference
- Invoice prefix, default payment terms, and default payment instructions
- Password-reset and sign-out actions from settings
- Supported currencies in code: USD, PKR, EUR, GBP, SAR, AED, CAD, and AUD

## Screenshots

Real application screenshots have not been added to this repository yet. This section is intentionally left without recreated or sample-data screens so the README does not misrepresent the current build.

When real screenshots are captured from the running app, add them under `docs/screenshots/` and link them here with captions for Dashboard, Clients, Projects, Time Tracking, Invoice Detail/PDF, and Reports.

## Technology stack

| Area | Technology |
| --- | --- |
| App framework | Flutter |
| Language | Dart (`sdk: ^3.11.5` in `pubspec.yaml`) |
| State management | Provider (`provider`) |
| Authentication | Firebase Authentication (`firebase_auth`) |
| Database | Cloud Firestore (`cloud_firestore`) |
| Firebase bootstrap | Firebase Core (`firebase_core`) |
| PDF generation | `pdf` |
| PDF preview/print/share | `printing` |
| Formatting | `intl` |
| Local preferences | `shared_preferences` |
| Typography | `google_fonts` |
| Linting | `flutter_lints` |
| Tests | `flutter_test` |

Configured Firebase platforms in the root project are Android, iOS, and Web. Windows, macOS, and Linux Firebase options currently throw `UnsupportedError`, so desktop should not be presented as a supported target yet.

## Architecture

GigLedger uses a layered Flutter structure. Screens render UI and collect input, providers expose observable state, repositories/services contain data and workflow logic, models define typed domain records, and Firebase provides identity and persistence.

```mermaid
flowchart TD
    User[Freelancer] --> UI[Flutter screens and widgets]
    UI --> Providers[Provider state layer]
    Providers --> Repositories[Repositories]
    Providers --> Services[Auth, client, timer, Firestore, and PDF services]
    Repositories --> Firestore[(Cloud Firestore)]
    Services --> Auth[Firebase Authentication]
    Services --> Firestore
    Services --> PDF[PDF preview, print, and share]
    Firestore --> Rules[Firestore security rules and indexes]
    Auth --> Gate[Verified-email AuthGate]
    Gate --> UI
```

### Layer responsibilities

- **`lib/screens/`** — feature screens for auth, dashboard, clients, projects, time tracking, invoices, reports, profile, and settings.
- **`lib/widgets/`** — reusable navigation, cards, inputs, buttons, states, client form fields, and dashboard chart widgets.
- **`lib/providers/`** — `ChangeNotifier` state for auth/profile/theme, clients, projects, time, invoices, and payments.
- **`lib/repositories/`** — Firestore streams and write workflows for clients, projects, time entries, invoices, and payments.
- **`lib/services/`** — authentication, Firestore collection access/profile repair, client validation, persistent timer transactions, and PDF generation.
- **`lib/models/`** — typed models and Firestore map conversion for users, clients, projects, time entries, active timer, invoices, line items, and payments.
- **`lib/core/`** — constants, theme/design tokens, and formatting/financial utilities.

For a deeper explanation, see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Project structure

```text
GigLedger_Flutter_Source/
├── android/                         # Android runner and Firebase config
├── ios/                             # iOS runner
├── web/                             # Web runner
├── lib/
│   ├── core/
│   │   ├── constants/               # App constants, currencies, statuses
│   │   ├── theme/                   # Light/dark theme and design tokens
│   │   └── utils/                   # Money/date formatting helpers
│   ├── models/                      # User, client, project, time, invoice, payment models
│   ├── providers/                   # Provider state management
│   ├── repositories/                # Firestore data workflows
│   ├── screens/
│   │   ├── auth/                    # Auth screen and verified-email gate
│   │   ├── clients/                 # Client list/detail/add/edit
│   │   ├── dashboard/               # Dashboard
│   │   ├── invoices/                # Invoice list/form/detail/PDF actions
│   │   ├── profile/                 # Profile
│   │   ├── projects/                # Project list/detail/form
│   │   ├── reports/                 # Reports
│   │   ├── settings/                # Settings
│   │   ├── time_tracking/           # Timer and time history
│   │   └── main_shell.dart          # Main navigation shell
│   ├── services/                    # Auth, Firestore, client, timer, PDF services
│   ├── widgets/                     # Shared UI components
│   ├── firebase_options.dart        # Generated Firebase options
│   ├── gigledger_app.dart           # Provider tree and MaterialApp
│   └── main.dart                    # Firebase initialization and app entry point
├── test/
│   ├── client_module_test.dart
│   ├── financial_and_model_test.dart
│   └── widget_test.dart
├── docs/
│   ├── ARCHITECTURE.md
│   └── FIREBASE_SETUP.md
├── firebase.json                    # FlutterFire + Firestore deploy configuration
├── firestore.indexes.json           # Composite Firestore indexes
├── firestore.rules                  # Firestore security rules
├── pubspec.yaml
└── gigledger_flutter/               # Older nested duplicate; see status notes
```

The **root project is the canonical application**. The nested `gigledger_flutter/` folder is an older duplicate that is still present in the repository and should not be used for new development unless the maintainer decides otherwise.

## Firestore data model

All business data is scoped below the authenticated user's document:

```text
users/{uid}
├── clients/{clientId}
├── projects/{projectId}
├── timeEntries/{entryId}
├── invoices/{invoiceId}
├── payments/{paymentId}
└── meta/
    ├── activeTimer
    └── counters
```

| Path | Purpose |
| --- | --- |
| `users/{uid}` | Freelancer profile, business details, default currency, date format, theme, invoice prefix, payment terms, and payment instructions |
| `clients/{clientId}` | Client/company contact details, category, hourly rate, currency, active state, address, country, and notes |
| `projects/{projectId}` | Client-linked project title, description, budget, hourly rate, currency, status, notes, start date, and deadline |
| `timeEntries/{entryId}` | Project-linked work session, start/end timestamps, duration, rate, currency, billable flag, and optional invoice link |
| `invoices/{invoiceId}` | Number, client/project links, snapshots, line items, totals, tax, discount, amount paid, dates, status, notes, and linked time-entry IDs |
| `payments/{paymentId}` | Invoice/client links, amount, currency, paid date, method, reference, and notes |
| `meta/activeTimer` | The single active/paused timer for the user |
| `meta/counters` | Invoice-number counter data |

Composite indexes are defined for project-by-client, time-entry-by-project, invoice-by-client, and payment-by-invoice queries in `firestore.indexes.json`.

## Authentication and security

GigLedger's current security model is based on Firebase Authentication, verified email ownership, per-user Firestore paths, and server-side Firestore rules.

- The app listens to Firebase Auth user changes and loads domain providers only for a verified email account.
- Unverified users see a dedicated verification screen instead of the main shell.
- Firestore domain collections require `request.auth.uid == userId` and `request.auth.token.email_verified == true`.
- Profile reads/creation/updates are owner-scoped; profile deletion is denied by rules.
- Rules validate allowed fields, field types, string lengths, currencies, statuses, date/payment-term options, and non-negative integer money fields for the main collections.
- Payments cannot be updated or deleted through the current rules; they form an immutable ledger.
- Invoice creation, draft deletion, payment recording, and timer start/pause/resume/stop use Firestore transactions where consistency matters.
- Client/project deletion is blocked in repositories when related historical records exist.

Important: rules in this repository are not proof that the same rules are deployed to the live Firebase project. Always verify the Firebase Console and deploy rules/indexes deliberately after testing. See [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md) and [SECURITY.md](SECURITY.md).

## Getting started

### Prerequisites

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml` (`sdk: ^3.11.5`)
- Dart SDK included with Flutter
- Android Studio/Android SDK for Android development
- Xcode and CocoaPods for iOS development on macOS
- A Firebase project with Authentication and Cloud Firestore
- Firebase CLI for deploying Firestore rules/indexes
- FlutterFire CLI if you need to regenerate Firebase platform configuration

Check the local toolchain first:

```bash
flutter --version
dart --version
flutter doctor
```

### Clone and install dependencies

```bash
git clone https://github.com/junaidkhan051/GigLedger_Flutter_Source.git
cd GigLedger_Flutter_Source
flutter pub get
```

Use the repository root as the Flutter project root. Do not run the app from the nested `gigledger_flutter/` duplicate.

## Firebase setup

The root project already contains generated Firebase configuration for Android, iOS, and Web, plus `firebase.json`, `firestore.rules`, and `firestore.indexes.json`. Before running against a real backend, confirm that the configured Firebase project is the one you intend to use and that these services are enabled:

1. **Authentication → Sign-in method → Email/Password**
2. **Cloud Firestore** database
3. Firestore rules and indexes deployed from this repository

If you are connecting your own Firebase project, regenerate configuration with FlutterFire instead of manually editing generated option values:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Then deploy Firestore configuration after reviewing it:

```bash
firebase login
firebase use --add
firebase deploy --only firestore:rules,firestore:indexes
```

Full step-by-step guidance, verification checks, and troubleshooting are in [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md).

## Run, test, and build

### Run in development

```bash
flutter pub get
flutter run
```

Run on Web:

```bash
flutter run -d chrome
```

List available devices:

```bash
flutter devices
```

### Analyze and test

```bash
flutter analyze
flutter test
```

Current tests cover client model/validation behavior, financial/formatter utilities, time/invoice model calculations, PDF byte generation, and selected responsive/theme widget rendering. They do not yet provide full Firebase Auth, Firestore repository/rules emulator, transaction, or end-to-end user-flow coverage.

### Build

Android APK:

```bash
flutter build apk --release
```

Android App Bundle:

```bash
flutter build appbundle --release
```

Web:

```bash
flutter build web --release
```

iOS (macOS with Xcode configured):

```bash
flutter build ios --release
```

Release builds still need production application ID, signing, Firebase platform files, and store metadata review before distribution.

## Configuration notes

- `lib/firebase_options.dart` is generated Firebase client configuration for Android, iOS, and Web. Regenerate it with FlutterFire when changing Firebase projects.
- `android/app/google-services.json` is the Android Firebase configuration file referenced by `firebase.json`.
- Do not commit service-account keys, private keys, passwords, or other server secrets. Firebase client configuration is not a substitute for Firestore security rules.
- The Android application ID is still `com.example.gigledger`.
- Android release builds currently use debug signing in `android/app/build.gradle.kts`; configure a real release keystore before publishing.
- Desktop Firebase options are not configured for Windows, macOS, or Linux.
- Verify the iOS Firebase plist/configuration in the iOS runner before claiming a production-ready iOS build.
- Default currency is USD, default invoice prefix is `INV`, and default payment terms are 14 days; users can change these in settings/profile data.

## Project status and limitations

GigLedger is a functional development project, not yet a store-ready production release.

Current verified repository facts:

- Default branch: `master`
- Root Flutter/Firebase application is the canonical project.
- PR #1, **“Fix critical auth, Firestore, and data integrity flaws,”** was merged into `master` on 2026-12-29. It added the verified-email gate, registration rollback/profile repair, delete-integrity checks, broader Firestore rule validation, and Firestore rules/index deployment configuration.
- The repository does not currently contain a CI workflow, so `flutter analyze` and `flutter test` are not automatically proven on every pull request.
- Real app screenshots are not yet committed.
- No open-source license file is currently included.

Known limitations and verification still needed:

- Live Firebase Email/Password enablement, Firestore creation, deployed rules/indexes, and end-to-end data flow must be verified in the target Firebase project.
- Because domain rules require a verified email, test registration/verification carefully before deploying tightened rules to an existing user base.
- Repository streams use fixed limits (clients 100, projects 150, invoices 150, payments 200, time entries 250). Dashboard/report totals can become incomplete for larger accounts until pagination or aggregate queries are added.
- Duplicate-client checking is client-side and can race if the same client is created concurrently.
- Payment stream errors are not surfaced as clearly as the other provider errors.
- Firebase Auth, Firestore rules/emulator, repository transaction, and complete user-journey integration tests are still needed.
- The nested `gigledger_flutter/` duplicate remains in the repo. Its useful setup/feature notes have been incorporated into this README and the docs; removal still needs a maintainer decision.
- Production release work remains: unique application ID, release signing, iOS Firebase configuration verification, app icons/store assets, privacy policy, and platform QA.

## Roadmap

- Add real screenshots and a short demo walkthrough
- Add CI for `flutter analyze` and `flutter test` after maintainer approval
- Add Firebase emulator tests for Firestore rules and repository transactions
- Add pagination or aggregate queries for large client/project/invoice/payment/time-entry histories
- Improve error surfacing for payment/profile streams
- Make duplicate-client prevention transaction-safe
- Decide whether to archive or remove the nested `gigledger_flutter/` duplicate
- Configure production Android application ID and release signing
- Verify iOS Firebase setup and complete platform QA
- Add export/backup options for freelancer records
- Evaluate reminders for overdue invoices and recurring invoices

## Contributing

Contributions should keep the root project as the canonical app, preserve per-user data isolation, and avoid committing secrets or generated build output.

Before opening a pull request:

```bash
flutter pub get
flutter analyze
flutter test
```

Read [CONTRIBUTING.md](CONTRIBUTING.md) for branch, commit, testing, Firebase, and pull-request guidance. Security issues should follow [SECURITY.md](SECURITY.md) instead of being posted with sensitive details in a public issue.

## Author

**Junaid Khan** — [GitHub: @junaidkhan051](https://github.com/junaidkhan051)

## License

No license file is currently included in this repository. Until the maintainer adds one, do not assume permission to copy, redistribute, or use the code beyond what GitHub's terms and applicable law allow.
