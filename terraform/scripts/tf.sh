#!/usr/bin/env bash
# Runs Terraform in the current environment folder (infra/staging, infra/prod, ...) with the shared setup:
#
#   - GOOGLE_PROJECT defaults to anyhoo-infra (the API quota project, see terraform/README.md)
#   - SENTRY_AUTH_TOKEN is read from the environment, else from ~/.config/anyhoo/sentry-token (override the
#     path with ANYHOO_SENTRY_TOKEN_FILE). If that file is not readable by you it is read with sudo, so it can be
#     root-only. It is only needed, and only read, when the folder uses the Sentry provider. It is never printed.
#
#   cd <app>/infra/staging
#   <kit>/terraform/scripts/tf.sh init [-upgrade]
#   <kit>/terraform/scripts/tf.sh plan        # saves tfplan and prints one line per change
#   <kit>/terraform/scripts/tf.sh apply       # applies the saved tfplan, then checks for "No changes"
#   <kit>/terraform/scripts/tf.sh <anything else>   # passed to terraform as is (state list, output, import ...)
#
# apply refuses a plan that destroys or replaces anything unless ALLOW_DESTROY=1 is set.
set -euo pipefail

cmd="${1:-}"
if [[ -z "$cmd" ]]; then
  sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
fi
shift

if ! ls ./*.tf >/dev/null 2>&1; then
  echo "No .tf files here. Run this from an environment folder such as infra/staging." >&2
  exit 1
fi

export GOOGLE_PROJECT="${GOOGLE_PROJECT:-anyhoo-infra}"

if grep -qs 'provider "sentry"' ./*.tf; then
  if [[ -z "${SENTRY_AUTH_TOKEN:-}" ]]; then
    token_file="${ANYHOO_SENTRY_TOKEN_FILE:-$HOME/.config/anyhoo/sentry-token}"
    if [[ -r "$token_file" ]]; then
      token="$(cat "$token_file")"
    else
      # Root-only file (recommended): read it with sudo. For su, set ANYHOO_SENTRY_TOKEN_CMD, for example
      #   ANYHOO_SENTRY_TOKEN_CMD="su root -c 'cat /etc/anyhoo/sentry-token' #"
      # The command gets the file path appended; the trailing # makes the shell ignore it.
      read_cmd="${ANYHOO_SENTRY_TOKEN_CMD:-sudo cat}"
      echo "Reading the Sentry token from $token_file with: ${read_cmd%% *} (root-only file)" >&2
      if ! token="$(eval "$read_cmd" "\"$token_file\"")" || [[ -z "$token" ]]; then
        echo "Could not read the Sentry token. Put it in $token_file (root only: sudo chmod 600), or export SENTRY_AUTH_TOKEN." >&2
        exit 1
      fi
    fi
    SENTRY_AUTH_TOKEN="$(printf '%s' "$token" | tr -d '[:space:]')"
    unset token
    export SENTRY_AUTH_TOKEN
  fi
fi

summary() {
  terraform show -json tfplan | jq -r '.resource_changes[] | select(.change.actions != ["no-op"]) | "\(.change.actions | join(","))\t\(.address)"'
}

case "$cmd" in
  init)
    terraform init "$@"
    ;;
  plan)
    terraform plan -out=tfplan "$@"
    echo
    echo "== changes =="
    summary || true
    if terraform show -json tfplan | jq -e '[.resource_changes[].change.actions[] | select(. == "delete")] | length > 0' >/dev/null; then
      echo
      echo "!! This plan destroys or replaces something. Read it before applying." >&2
    fi
    ;;
  apply)
    if [[ ! -f tfplan ]]; then
      echo "No tfplan here. Run 'plan' first, read it, then 'apply'." >&2
      exit 1
    fi
    if terraform show -json tfplan | jq -e '[.resource_changes[].change.actions[] | select(. == "delete")] | length > 0' >/dev/null \
      && [[ "${ALLOW_DESTROY:-}" != "1" ]]; then
      echo "Refusing to apply: the plan destroys or replaces something. Set ALLOW_DESTROY=1 if that is intended." >&2
      exit 1
    fi
    terraform apply "$@" tfplan
    rm -f tfplan
    echo
    echo "== check: a new plan should say No changes =="
    terraform plan -no-color | grep -E "^(Plan:|No changes)" || true
    ;;
  *)
    terraform "$cmd" "$@"
    ;;
esac
