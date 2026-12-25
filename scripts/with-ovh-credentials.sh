#!/usr/bin/env bash
# Run a command with the OVH credentials from KeePass in its environment.
#
#   scripts/with-ovh-credentials.sh terraform -chdir=terraform/ovh/cluster plan
#
# Every entry in the KeePass group (default OVH/gtlab) becomes one environment
# variable: entry title = variable name, Password field = value. Nothing is
# written to disk. The master password is asked once.
#
# Needs KEEPASS_DB (and KEEPASS_KEYFILE if the database uses a key file), set
# in your shell profile. When the variables are already set (for example in
# GitHub Actions), KeePass is skipped.
set -euo pipefail

if [[ $# -eq 0 ]]; then
  echo "usage: $0 <command> [args...]" >&2
  exit 2
fi

if [[ -n "${OVH_APPLICATION_KEY:-}" && -n "${AWS_ACCESS_KEY_ID:-}" ]]; then
  exec "$@"
fi

group="${KEEPASS_GROUP:-OVH/gtlab}"
: "${KEEPASS_DB:?set KEEPASS_DB to the path of your .kdbx file}"
if [[ ! -f "$KEEPASS_DB" ]]; then
  echo "KEEPASS_DB does not point to a file: $KEEPASS_DB" >&2
  exit 1
fi

key_args=()
if [[ -n "${KEEPASS_KEYFILE:-}" ]]; then
  if [[ ! -f "$KEEPASS_KEYFILE" ]]; then
    echo "KEEPASS_KEYFILE does not point to a file: $KEEPASS_KEYFILE" >&2
    exit 1
  fi
  key_args=(-k "$KEEPASS_KEYFILE")
fi

read -r -s -p "KeePass master password: " master_password
echo >&2

kp() {
  printf '%s\n' "$master_password" | keepassxc-cli "$1" -q ${key_args[@]+"${key_args[@]}"} "${@:2}" 2>/dev/null
}

if ! entries="$(kp ls "$KEEPASS_DB" "$group")"; then
  echo "Could not open $KEEPASS_DB or group $group (wrong password?)" >&2
  exit 1
fi

count=0
while IFS= read -r name; do
  [[ -z "$name" || "$name" == */ ]] && continue   # skip subgroups
  if [[ ! "$name" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
    echo "Skipping entry '$name': not a valid variable name" >&2
    continue
  fi
  value="$(kp show -a Password "$KEEPASS_DB" "$group/$name")"
  export "$name=$value"
  count=$((count + 1))
done <<< "$entries"

unset master_password
echo "Loaded $count variables from KeePass group $group" >&2
exec "$@"
