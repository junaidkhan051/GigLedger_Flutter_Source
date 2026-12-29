# Contributing to GigLedger

Thank you for helping improve GigLedger. This project is a Flutter/Firebase freelancer management app. The repository root is the canonical Flutter project; the nested `gigledger_flutter/` folder is an older duplicate and should not receive new feature work unless the maintainer explicitly decides otherwise.

## Before you start

- Search existing issues and pull requests to avoid duplicate work.
- For a large feature, architecture change, Firebase data-model change, or security-rule change, open an issue first and describe the user problem, proposed behavior, affected collections, and migration impact.
- Never commit passwords, service-account keys, private keys, local keystores, or personal Firebase credentials.
- Do not use fake production data or mock APIs in production features.

## Local setup

```bash
git clone https://github.com/junaidkhan051/GigLedger_Flutter_Source.git
cd GigLedger_Flutter_Source
flutter pub get
flutter doctor
```

Use a Firebase project you control for development. Enable Email/Password authentication and Cloud Firestore, then review [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md) before deploying rules or indexes.

## Branch and commit guidance

Create a focused branch from `master`, for example:

```text
feature/invoice-reminders
fix/payment-error-state
docs/firebase-setup
test/firestore-rules
```

Keep commits small and descriptive. A useful format is:

```text
Add overdue invoice reminder state
Fix payment stream error handling
Document Firebase emulator setup
```

Avoid mixing unrelated formatting, generated files, nested-duplicate cleanup, and feature changes in one pull request.

## Development rules

- Follow the existing layered structure: screens/widgets → providers → repositories/services → models/Firebase.
- Keep business data scoped under `users/{uid}`.
- Preserve the verified-email gate for domain data.
- Update `firestore.rules` and `firestore.indexes.json` when a change adds collections, fields, statuses, currencies, or query shapes.
- Prefer Firestore transactions for multi-document consistency, such as invoice numbering, payment recording, and timer state changes.
- Store main financial amounts in integer minor units where the existing models do so.
- Surface stream/repository errors to the user; an error state must not look like empty data.
- Do not weaken delete-integrity checks without a replacement that prevents orphaned records.
- Add or update tests for model calculations, validation, widget behavior, and any changed workflow that can be tested locally.

## Verification

Run these before opening a pull request:

```bash
flutter pub get
flutter analyze
flutter test
```

If your change touches Firebase behavior, also test with a development Firebase project or emulator and describe exactly what you verified, for example:

- Register a new user and confirm the verification gate appears.
- Verify the email and confirm the main shell loads.
- Create a client/project/time entry/invoice/payment and confirm balances update.
- Confirm an unverified or different user cannot read the first user's data.
- Deploy rules/indexes only to a development project unless the maintainer approves production deployment.

If Flutter or Firebase verification could not be run, say so plainly in the pull request instead of marking it as tested.

## Pull requests

A good pull request includes:

- What changed and why
- Screenshots or a short recording for UI changes, using non-sensitive sample data
- Firebase/rules/index impact, if any
- Test commands and results
- Known limitations or follow-up work

The maintainer may request changes before merging. Do not merge your own pull request unless you are the maintainer or have explicit approval.

## Documentation

Update the README or docs when behavior, setup, commands, data model, security rules, or limitations change. Documentation should describe the code that exists, not planned features as if they were already shipped.
