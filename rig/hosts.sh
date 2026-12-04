#!/bin/bash
# Make each worker name resolve to this Mac's direct Thunderbolt address for that worker.
# Run once on every Mac (asks for sudo). Undo: sudo sed -i '' '/# mmh3-tb$/d' /etc/hosts
set -euo pipefail
source "$(dirname "$0")/config.sh"
LINES=$(hosts_for "$(hostname -s)" | sed 's/$/ # mmh3-tb/')
[ -n "$LINES" ] || { echo "no entry for $(hostname -s) in config.sh"; exit 1; }
sudo sed -i '' '/# mmh3-tb$/d' /etc/hosts
echo "$LINES" | sudo tee -a /etc/hosts >/dev/null
sudo dscacheutil -flushcache
grep mmh3-tb /etc/hosts
