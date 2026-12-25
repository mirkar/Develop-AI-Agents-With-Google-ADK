#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
env_path="$script_dir/.env"

if [ ! -f "$env_path" ]; then
  printf 'Agent configuration file not found: %s\n' "$env_path" >&2
  exit 1
fi

project_entries=$(awk '
  /^[ \t]*(export[ \t]+)?GOOGLE_CLOUD_PROJECT[ \t]*=/ { count++ }
  END { print count + 0 }
' "$env_path")
if [ "$project_entries" -ne 1 ]; then
  printf '%s\n' 'The agent .env must contain exactly one GOOGLE_CLOUD_PROJECT entry.' >&2
  exit 1
fi

project_id=$(sed -nE "s/^[[:blank:]]*(export[[:blank:]]+)?GOOGLE_CLOUD_PROJECT[[:blank:]]*=[[:blank:]]*(\"([a-z][a-z0-9-]{4,28}[a-z0-9])\"|'([a-z][a-z0-9-]{4,28}[a-z0-9])'|([a-z][a-z0-9-]{4,28}[a-z0-9]))([[:blank:]]+#.*)?[[:space:]]*$/\3\4\5/p" "$env_path")
case "$project_id" in
 *[!a-z0-9-]*)
    printf '%s\n' 'GOOGLE_CLOUD_PROJECT in the agent .env must be a valid Google Cloud project ID.' >&2
    exit 1
    ;;
esac
if [ "${#project_id}" -lt 6 ] || [ "${#project_id}" -gt 30 ]; then
  printf '%s\n' 'GOOGLE_CLOUD_PROJECT in the agent .env must be a valid Google Cloud project ID.' >&2
  exit 1
fi
case "$project_id" in
 [a-z]*[a-z0-9]) ;;
 *)
   printf '%s\n' 'GOOGLE_CLOUD_PROJECT in the agent .env must start with a lowercase letter and end with a lowercase letter or digit.' >&2
    exit 1
    ;;
esac

if deployment_output=$(adk deploy agent_engine \
  "--project=$project_id" \
  --region="us-west1" \
  --display_name="Initial samples agent_02" \
  "$script_dir" 2>&1); then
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

if [ -d "$env_path" ]; then
  printf 'Agent configuration path is a directory: %s\n' "$env_path" >&2
  exit 1
fi

umask 077
env_temp=$(mktemp "$script_dir/.env.XXXXXX")
trap 'rm -f "$env_temp"' 0
trap 'exit 1' 1 2 15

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

mv -f "$env_temp" "$env_path"
printf 'Saved RESOURCE_ID=%s to %s\n' "$resource_id" "$env_path"
