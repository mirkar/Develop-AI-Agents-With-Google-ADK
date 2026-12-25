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

resource_id_entries=$(awk '
  /^[ \t]*(export[ \t]+)?RESOURCE_ID[ \t]*=/ { count++ }
  END { print count + 0 }
' "$env_path")
if [ "$resource_id_entries" -ne 1 ]; then
  printf '%s\n' 'The agent .env must contain exactly one RESOURCE_ID entry.' >&2
  exit 1
fi

resource_id=$(sed -nE "s/^[[:blank:]]*(export[[:blank:]]+)?RESOURCE_ID[[:blank:]]*=[[:blank:]]*(\"([0-9]+)\"|'([0-9]+)'|([0-9]+))([[:blank:]]+#.*)?[[:space:]]*$/\3\4\5/p" "$env_path")
case "$resource_id" in
  ''|*[!0-9]*)
    printf '%s\n' 'RESOURCE_ID in the agent .env must be a numeric Agent Engine ID.' >&2
    exit 1
    ;;
esac

adk deploy agent_engine \
  "--project=$project_id" \
  --region="us-west1" \
  "--agent_engine_id=$resource_id" \
  --display_name="Initial samples agent_02" \
  "$script_dir"
