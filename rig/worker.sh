#!/bin/bash
# Start a worker on this Mac, listening only on its Thunderbolt address, and restart it if it exits.
#
# The worker has no authentication: listen only on a direct Thunderbolt link address, never on LAN or Wi-Fi.
#
# Run it from Terminal.app, not over ssh: a process started over ssh has no Local Network
# permission on macOS, and its connections to the other workers fail with "No route to host".
#
# VRAM_BUDGET is how much of the DiT the worker keeps in memory (GB); the rest streams from the SSD.
# Lower was not slower here (14 GB: 330 s and 2.4 GB of swap; 6 GB: 324 s and no swap).
# The film was rendered with 14. MMH3_DIT_KEEP_NONE=1 (needs mmh3-local.patch) keeps no block resident.
source "$(dirname "$0")/config.sh"
IP=$(listen_for "$(hostname -s)")
[ -n "$IP" ] || { echo "$(hostname -s) is not a worker in config.sh"; exit 1; }
while :; do
  until ifconfig | grep -q "inet $IP "; do echo "[$(date +%T)] waiting for $IP"; sleep 10; done
  echo "[$(date +%T)] worker on $IP:$MMH3_PORT, budget ${VRAM_BUDGET:-14} GB"
  "$MMH3" worker --listen "$IP:$MMH3_PORT" --models "$MMH3_MODELS" \
    --vram-budget "${VRAM_BUDGET:-14}" --idle-unload "${IDLE_UNLOAD:-60}"
  echo "[$(date +%T)] worker exited, restarting in 5 s"; sleep 5
done
