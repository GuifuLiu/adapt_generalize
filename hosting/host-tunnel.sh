#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Docker owns the service; screen only follows logs and never forwards signals.
# Keep the existing tunnel process (and URL) when opening another viewer.
if tunnel_running="$(docker inspect --format '{{.State.Running}}' adapt-study-tunnel 2>/dev/null)"; then
  if [[ "$tunnel_running" == true ]]; then
    exec docker logs --follow --tail=40 adapt-study-tunnel
  fi
  docker start adapt-study-tunnel
else
  docker run --detach --name adapt-study-tunnel --network adapt-study_default \
    --restart unless-stopped cloudflare/cloudflared:latest \
    tunnel --no-autoupdate --protocol http2 --url http://web:8080
fi
exec docker logs --follow --tail=40 adapt-study-tunnel
