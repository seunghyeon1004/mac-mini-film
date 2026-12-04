#!/bin/bash
# Render a folder of shot prompts overnight on the Thunderbolt rig, one 5-second clip per prompt.
#
# Usage: RUN=takes bash rig/render.sh shots/
#   shots/   pNN.txt files from film/make_prompts.py. A first line "#refs: a.png b.png" passes those
#            pictures as <Picture 1>, <Picture 2>... (paths relative to shots/).
#   RUN      output folder. Clips that already exist there are skipped, so a failed or edited
#            shot is re-rendered by deleting (or moving away) its clip-N.mp4 and running again.
#
# Before every clip it waits for: the start window in config.sh, at least two workers reachable,
# and normal memory pressure on every Mac. While a clip renders it watches the log, and if the log
# stops changing for STALL seconds (a worker that hangs without an error), it kills the leader
# and retries. Every failure mode it guards against happened at least once.
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); source "$HERE/config.sh"
SHOTS=${1:?usage: render.sh shots/}; RUN=${RUN:-takes}; mkdir -p "$RUN"; LOG=$RUN/run.log
W=${W:-960}; H=${H:-544}; STEPS=${STEPS:-8}; STALL=${STALL:-480}; COOL=${COOL:-60}
LORA=minimax_h3_ref2v_turbo_8step_v1.0_768p_comfyui_bf16.safetensors
log(){ echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG"; }

gate(){   # returns when it is safe to start a clip; sets UP to the reachable workers
  local last=""
  while :; do
    local busy="" hm; hm=$(date +%H%M)
    (( 10#$hm < 10#$START_FROM || 10#$hm >= 10#$START_UNTIL )) && busy="outside the start window $START_FROM-$START_UNTIL"
    if [ -z "$busy" ]; then
      UP=""; for w in $WORKERS; do nc -z -G 3 "$w" "$MMH3_PORT" 2>/dev/null && UP+=" $w"; done
      (( $(echo $UP | wc -w) < 2 )) && busy="only${UP:- no} workers reachable, check the cables"
    fi
    if [ -z "$busy" ]; then   # macOS memory pressure: 1 normal, 2 warning, 4 critical
      local q='sysctl -n kern.memorystatus_vm_pressure_level' lv
      lv=$(eval "$q"); (( lv > 1 )) && busy="leader under memory pressure ($lv)"
      for h in $WORKER_SSH; do
        lv=$(ssh -n -o ConnectTimeout=5 "$h" "$q" 2>/dev/null); [ -n "$lv" ] && (( lv > 1 )) && busy="$h under memory pressure ($lv)"
      done
    fi
    [ -z "$busy" ] && return 0
    [ "$busy" != "$last" ] && log "waiting: $busy"; last=$busy; sleep 120
  done
}

i=0
for P in $(ls "$SHOTS"/p*.txt | sort -V); do
  i=$((i+1)); OUT=$RUN/clip-$i.mp4
  [ -s "$OUT" ] && { log "clip $i exists, skipped"; continue; }
  gate
  REFS=""; first=$(head -1 "$P"); PROMPT=$RUN/prompt-$i.txt
  if [[ "$first" == "#refs:"* ]]; then
    for r in ${first#\#refs:}; do REFS+=" --reference $SHOTS/$r"; done; tail -n +2 "$P" > "$PROMPT"
  else cp "$P" "$PROMPT"; fi
  ACTIVE=""; for w in $UP; do ACTIVE+=" --worker $w --worker-units steps"; done
  # The leader also encodes and decodes, so it takes a smaller share of the steps (local patch).
  (( $(echo $UP | wc -w) < 3 )) && export MMH3_RANK_SCALE=0.5,1,1 || export MMH3_RANK_SCALE=0.4,1,1,1
  log "clip $i start: $(basename "$P") on leader +$UP"; T0=$(date +%s)
  for TRY in 1 2 3; do
    (( TRY > 1 )) && gate
    "$MMH3" generate --models "$MMH3_MODELS" --prompt-file "$PROMPT" --seed $((${SEED:-1}+i)) \
      --width "$W" --height "$H" --frames 121 --steps "$STEPS" --attention dense --vram-budget 8 \
      --shift-video 6 --shift-audio 3 --lora "$LORA" $REFS \
      --local-worker --worker-units steps $ACTIVE --out "$OUT" >> "$RUN/clip-$i.log" 2>&1 < /dev/null &
    PID=$!; STALLED=0
    while kill -0 $PID 2>/dev/null; do
      sleep 20
      if (( $(date +%s) - $(stat -f %m "$RUN/clip-$i.log") > STALL )); then
        STALLED=1; log "clip $i: log silent for ${STALL}s, killing the leader (try $TRY/3)"
        kill $PID; sleep 5; kill -9 $PID 2>/dev/null; break
      fi
    done
    wait $PID; RC=$?
    (( STALLED == 0 && RC == 0 )) && break
    rm -f "$OUT"; RC=1; sleep 90
  done
  log "clip $i done rc=$RC in $(( $(date +%s) - T0 ))s"
  (( RC != 0 )) && { log "giving up, see $RUN/clip-$i.log"; exit 1; }
  sleep "$COOL"
done
log "all clips rendered in $RUN"
