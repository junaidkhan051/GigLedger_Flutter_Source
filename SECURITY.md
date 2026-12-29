# Security Policy

## Supported version

GigLedger is under active development. Security fixes should target the latest code on the `master` branch unless the maintainer states otherwise.

## Reporting a vulnerability

Please do not publish exploit details, credentials, private user data, or Firebase project secrets in a public issue.

If GitHub private vulnerability reporting is enabled for this repository, use **Security → Report a vulnerability**. Otherwise, contact the maintainer through GitHub profile [@junaidkhan051](https://github.com/junaidkhan051) and share only the minimum details needed to reproduce the issue safely.

A useful report includes:

- Affected screen, repository/service, collection, or rule
- Steps to reproduce with a test account
- Expected behavior and actual behavior
- Whether another user's data, an unverified account, or financial records are affected
- Screenshots/logs with secrets and personal data removed

## Security model in this repository

- Firebase Authentication provides user identity.
- The app loads domain data only after email verification.
- Firestore business data is scoped under `users/{uid}`.
- Firestore rules require owner access and a verified email for domain collections.
- Rules validate allowed fields and value ranges for profile, client, project, time-entry, invoice, payment, and active-timer documents.
- Payments are immutable through the current rules.
- Multi-document financial/timer workflows use Firestore transactions in the app code.

## Important deployment notes

- Repository rules are not automatically deployed. Verify the live Firebase Console rules and indexes before relying on them.
- Test tightened rules in a development project or emulator first. Domain collections require a verified email, so deploying without a migration/communication plan can lock out unverified existing users.
- Firebase client configuration files identify the Firebase project/app; they are not a replacement for Authentication and Firestore rules.
- Never commit service-account JSON, private keys, keystores, passwords, or admin credentials.
- Before production release, replace the example Android application ID, configure release signing, verify iOS Firebase configuration, and review Firebase project access/IAM.

## Scope

Security reports about authentication bypass, cross-user data access, Firestore rule weaknesses, invoice/payment integrity, timer consistency, or secret exposure are in scope. Reports that require already-compromised maintainer credentials or physical access to an unlocked device are lower priority unless they expose a broader app flaw.
