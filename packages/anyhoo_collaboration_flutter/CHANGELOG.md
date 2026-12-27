## 0.2.0

Breaking, see the README: `getLink(document, role, {action, profile})`, sharing is turned on every time and awaited, the
state carries the role, new `setSharing`, `changeCollaborationStatus` awaits and emits. Merged from the better parts of
HazardPlay's own cubits.

## 0.1.0

First version.
* `CollaborationFeature`: the repositories, `CollaborationCubit`, `/share` and the accept-invite page as one entry in the app's feature list. Needs `anyhoo_app_shell` 0.0.3.
