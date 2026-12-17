#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
hosting_dir="$PWD"
for role in public tunnel; do
  if [[ "$role" == public ]]; then
    screen_name=adapt-study
  else
    screen_name=adapt-study-tunnel
  fi
  unit_name="${screen_name}-screen.service"
  if systemctl --user cat "$unit_name" >/dev/null 2>&1; then
    systemctl --user start "$unit_name"
  else
    systemd-run --user --unit="$unit_name" \
      --property=Restart=on-failure --property=RestartSec=5s \
      /usr/bin/screen -D -m -L -Logfile "$hosting_dir/private/${role}-screen.log" \
      -S "$screen_name" "$hosting_dir/host-${role}.sh"
  fi
done
