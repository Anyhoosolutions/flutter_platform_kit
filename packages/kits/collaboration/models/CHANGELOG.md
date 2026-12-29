## 0.1.2

The `collaboration` rules fragment lets only the joiner read an `inviteAcceptances` document (any signed-in user could read
any). A missing document is still readable, because `acceptInvite` looks for an earlier attempt before it creates one.
Apps that include the fragment get this when they regenerate their rules.

## 0.1.1

* Ships the `collaboration` Firestore rules fragment in `rules/fragments/collaboration.rules` (moved from `anyhoo_firestore_rules`), with
  its emulator tests in `rules-tests/`.
