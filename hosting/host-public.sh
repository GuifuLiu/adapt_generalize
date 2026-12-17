#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Start independently of this terminal; screen is only a log viewer.
docker compose -p adapt-study -f compose.yaml -f compose.public.yaml up --detach
exec docker compose -p adapt-study -f compose.yaml -f compose.public.yaml logs --follow --tail=40 --no-color
