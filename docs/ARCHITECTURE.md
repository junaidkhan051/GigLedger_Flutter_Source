# GigLedger Architecture

This document explains how the root Flutter project is organized and how data moves through the app. It describes the current code, not a planned rewrite.

## Goals

- Keep freelancer records connected: client → project → time entry → invoice → payment.
- Isolate every user's business data under `users/{uid}`.
- Require a verified email before loading domain data.
- Keep UI, state, data workflows, and domain models separate enough to test and extend.
- Use Firestore transactions where several documents must change consistently.

## High-level flow

```mermaid
flowchart TD
    Main[lib/main.dart] --> FirebaseInit[Firebase.initializeApp]
    FirebaseInit --> App[GigLedgerApp]
    App --> Providers[MultiProvider]
    Providers --> Gate[AuthGate]
    Gate -->|No user| AuthScreen[AuthScreen]
    Gate -->|Unverified email| Verify[EmailVerificationScreen]
    Gate -->|Verified user| Shell[MainShell]
    Shell --> Screens[Dashboard, Clients, Projects, Time, Invoices, Reports, Profile, Settings]
    Screens --> State[Providers]
    State --> Repos[Repositories]
    State --> Services[Services]
    Repos --> Firestore[(Cloud Firestore)]
    Services --> FirebaseAuth[Firebase Authentication]
    Services --> Firestore
    Services --> Pdf[PDF generation, print, share]
```

## Entry point and provider tree

`lib/main.dart` initializes Flutter bindings, initializes Firebase with `DefaultFirebaseOptions.currentPlatform`, and runs `GigLedgerApp`.

`lib/gigledger_app.dart` creates these providers:

- `AppAuthProvider`
- `ClientProvider`
- `ProjectProvider`
- `TimeProvider`
- `InvoiceProvider`
- `PaymentProvider`

`MaterialApp` uses the light/dark themes from `lib/core/theme/app_theme.dart`, the theme mode from `AppAuthProvider`, and `AuthGate` as the home widget.

## Authentication gate

`AppAuthProvider` listens to Firebase Auth user changes, watches the Firestore profile, applies theme preference, and repairs a missing profile when needed.

`AuthGate` has three main states:

1. **Initializing:** show a loading indicator.
2. **No signed-in user:** show `AuthScreen`.
3. **Signed in but email not verified:** show `EmailVerificationScreen` and pass `null` to domain providers so stale in-memory data is cleared.
4. **Verified user:** pass the UID to domain providers and show `MainShell`.

Registration creates the Firebase Auth account, writes the Firestore profile, and sends a verification email. If profile creation fails, the service attempts to delete the newly-created Auth account to avoid a half-registered email. If a profile is missing later, `FirestoreService.ensureProfile()` can repair it.

## Layers

### Screens and widgets

Screens live under `lib/screens/` by feature. They collect input, call providers/repositories/services, and render loading, empty, error, and success states. Shared UI pieces live under `lib/widgets/`, including navigation, cards, inputs, buttons, state views, client form fields, and the dashboard earnings chart.

### Providers

Providers are `ChangeNotifier` classes that subscribe to Firestore streams for the verified UID and expose lists, selected records, loading state, and errors to widgets. `syncUser(uid)` starts or clears subscriptions when auth state changes.

Known provider limitation: payment stream errors are currently swallowed more quietly than client/project/time/invoice errors, so that path should be improved before relying on it for production support.

### Repositories

Repositories own Firestore queries and write workflows:

- `ClientRepository` — client streams, create/update/save, and delete protection.
- `ProjectRepository` — project streams, client existence validation, status updates, and delete protection.
- `TimeRepository` — time-entry streams, manual entries, and invoiced-entry delete protection.
- `InvoiceRepository` — invoice streams, transactional creation/numbering, draft edit/delete, status updates, and transactional payment recording.
- `PaymentRepository` — payments for an invoice and all-payments stream.

Current stream limits are fixed: clients 100, projects 150, invoices 150, payments 200, and time entries 250. Larger accounts need pagination or aggregate queries before dashboard/report totals can be treated as complete.

### Services

- `AuthService` — sign-in, registration/profile creation/rollback, verification, password reset, and sign-out.
- `FirestoreService` — current-user document/collection references, profile watching/loading/repair/update.
- `ClientService` — client validation and duplicate email/phone checks.
- `TimerService` — transactional active-timer start, pause, resume, stop-and-save, discard, and stream.
- `PdfService` — invoice PDF document generation from saved invoice data.

### Models

Models convert between typed Dart objects and Firestore maps:

- `UserModel`
- `ClientModel` and `ClientCategory`
- `ProjectModel`
- `TimeEntryModel` and `ActiveTimerModel`
- `InvoiceModel` and `InvoiceLineItem`
- `PaymentModel`

Financial values in project, time-entry, invoice, and payment models are stored as integer minor units. Client hourly rate is currently stored as a number in the client model/rules, so contributors should be careful when converting between client rate display values and minor-unit financial records.

## Firestore structure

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

Relationships are stored by IDs:

- Project → `clientId`
- Time entry → `projectId`, optional `invoiceId`
- Invoice → `clientId`, optional `projectId`, `timeEntryIds`, line-item `timeEntryId`
- Payment → `invoiceId`, `clientId`
- Active timer → `projectId`

Invoices also store `clientSnapshot` and `freelancerSnapshot` maps. Snapshots preserve the billing details at invoice creation time even if profiles change later.

## Consistency rules in app code

- A client cannot be deleted when related projects, invoices, or payments exist.
- A project cannot be deleted when related time entries, invoices, or an active timer exist.
- An invoiced time entry cannot be deleted.
- Invoice creation checks selected time entries inside a transaction and marks them with the new invoice ID.
- Invoice numbering uses `meta/counters` inside the creation transaction.
- Draft invoice deletion releases linked time entries in a transaction.
- Payment recording checks invoice existence, remaining balance, and amount validity inside a transaction.
- Timer start/pause/resume/stop uses transactions to protect the single active-timer document.

## Firestore rules and indexes

`firestore.rules` enforces owner + verified-email access for domain collections and validates document shape/value ranges. Payments are immutable through rules. Profile deletion and counter deletion are denied.

`firestore.indexes.json` defines composite indexes for:

- Projects by `clientId` + `createdAt`
- Time entries by `projectId` + `startAt`
- Invoices by `clientId` + `createdAt`
- Payments by `invoiceId` + `paidAt`

Rules/index files in the repo must be deployed and verified in Firebase before they protect a live project.

## Platform notes

- Root project contains Android, iOS, and Web runners.
- Firebase options are configured for Android, iOS, and Web.
- Windows, macOS, and Linux Firebase options throw `UnsupportedError`.
- Android application ID is still `com.example.gigledger` and release signing still uses debug keys.
- Verify iOS Firebase configuration files before production iOS release.

## Nested duplicate

`gigledger_flutter/` is an older nested project with a smaller feature set and only a Windows folder in the inspected tree. The root project has the Provider/repository layers, reports/profile/settings screens, tests, and more complete Firestore rules/indexes. Treat the root as canonical and do not copy code from the nested duplicate without comparing behavior and security rules first.
