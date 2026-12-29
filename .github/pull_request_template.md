## Summary

<!-- What changed and why? Keep this focused on one problem or feature. -->

## Type of change

- [ ] Bug fix
- [ ] Feature
- [ ] Documentation
- [ ] Refactor
- [ ] Test
- [ ] Firebase rules/indexes
- [ ] Other:

## Screenshots / demo

<!-- Required for UI changes. Use non-sensitive sample data. Write "Not applicable" for non-UI changes. -->

## Firebase and data impact

- [ ] No Firebase/data-model change
- [ ] Firestore fields/collections changed
- [ ] `firestore.rules` changed
- [ ] `firestore.indexes.json` changed
- [ ] Migration or manual Firebase Console step required

<!-- Describe affected collections, rule changes, deployment order, and rollback notes. -->

## Verification

Commands run:

```bash
flutter pub get
flutter analyze
flutter test
```

Results:

<!-- Paste concise results. If a command was not run, say why. -->

Manual checks:

- [ ] Verified-email gate still protects domain data
- [ ] Client/project/time/invoice/payment flow checked, if affected
- [ ] Cross-user data isolation checked, if auth/rules/data paths changed
- [ ] PDF preview/print/share checked, if invoice/PDF code changed
- [ ] Not applicable

## Checklist

- [ ] I used the repository root project, not the nested `gigledger_flutter/` duplicate
- [ ] I did not commit secrets, keystores, service-account keys, or personal data
- [ ] I updated README/docs for behavior, setup, data-model, or limitation changes
- [ ] I added or updated tests where practical
- [ ] Known limitations/follow-up work are listed below

## Known limitations / follow-up

<!-- Anything reviewers should know before merging. -->
