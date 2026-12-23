#!/usr/bin/env bash
# Turns `terraform output -json app` (from one environment directory) into the values an app needs.
#
#   cd infra/staging && ../../path/to/render_app_config.sh [firebaserc|dsn|options]
#
#   firebaserc  the project id, to put under the alias in .firebaserc
#   dsn         the Sentry DSN, for the secrets file (pipe it, do not commit it)
#   options     web FirebaseOptions values as JSON, for firebase_options_*.dart
set -euo pipefail

what="${1:-firebaserc}"
json="$(terraform output -json app)"

case "$what" in
  firebaserc) jq -r '"\(.environment)\t\(.project_id)"' <<<"$json" ;;
  dsn)        jq -er '.sentry_dsn // empty' <<<"$json" ;;
  options)    jq '{projectId: .project_id, storageBucket: .storage_bucket, appIds: {android: .android_app_id, ios: .ios_app_id, web: .web_app_id}, web: .web_config}' <<<"$json" ;;
  *) echo "unknown: $what (firebaserc|dsn|options)" >&2; exit 2 ;;
esac
