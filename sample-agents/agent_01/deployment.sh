#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if deployment_output=$(adk deploy agent_engine \
  --project="gen-lang-client-0737657108" \
  --region="us-west1" \
  --display_name="Initial samples agent_01" \
  "$PWD" 2>&1); then
  printf '%s\n' "$deployment_output"
else
  deployment_exit_code=$?
  printf '%s\n' "$deployment_output" >&2
  exit "$deployment_exit_code"
fi

resource_id=$(printf '%s\n' "$deployment_output" |
  sed -nE 's#^Deployed to Agent Platform:[[:space:]]*projects/[^/[:space:]]+/locations/[^/[:space:]]+/reasoningEngines/([0-9]+)[[:space:]]*$#\1#p')
case "$resource_id" in
  ''|*[!0-9]*)
    printf '%s\n' 'Deployment succeeded, but the Agent Platform resource ID could not be found in the deployment output.' >&2
    exit 1
    ;;
esac

env_path="$script_dir/.env"
if [ -d "$env_path" ]; then
  printf 'Agent configuration path is a directory: %s\n' "$env_path" >&2
  exit 1
fi

umask 077
env_temp=$(mktemp "$script_dir/.env.XXXXXX")
trap 'rm -f "$env_temp"' 0
trap 'exit 1' 1 2 15

if [ -f "$env_path" ]; then
  awk -v resource_id="$resource_id" '
    /^[ \t]*RESOURCE_ID[ \t]*=/ {
      if (!updated) {
        print "RESOURCE_ID=" resource_id
        updated = 1
      }
      next
    }
    { print }
    END {
      if (!updated) {
        print "RESOURCE_ID=" resource_id
      }
    }
  ' "$env_path" > "$env_temp"
else
  printf 'RESOURCE_ID=%s\n' "$resource_id" > "$env_temp"
fi

mv -f "$env_temp" "$env_path"
printf 'Saved RESOURCE_ID=%s to %s\n' "$resource_id" "$env_path"
