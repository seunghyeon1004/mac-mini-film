#!/bin/bash
# Run every minute (launchd or cron) on every Mac. Writes one line to linkwatch.log only when the state
# of its own Thunderbolt links changes. Comparing the logs of two Macs tells a bad cable from a bad Mac:
# if both ends record the drop at the same minute, it is the cable or the port.
# Assumes the 10.77.<pair>.<node> addressing from config.example.sh, with single-digit node numbers
# (up to nine Macs).
LOG=${LOG:-$HOME/linkwatch.log}; ST=${ST:-$HOME/.linkwatch.state}
cur=""
for i in en2 en3 en4 en5 en6 en7; do
  ip=$(ifconfig $i 2>/dev/null | awk '/inet 10\.77\./{print $2}'); [ -z "$ip" ] && continue
  st=$(ifconfig $i | awk '/status:/{print $2}')
  net=${ip#10.77.}; pair=${net%%.*}; me=${net#*.}; peer=${pair/$me/}
  ping -c1 -t1 10.77.$pair.$peer >/dev/null 2>&1 && p=ok || p=DOWN
  cur+="$i(node$peer)=$st/$p "
done
if [ "$cur" != "$(cat "$ST" 2>/dev/null)" ]; then echo "$(date '+%F %T') $cur" >> "$LOG"; echo "$cur" > "$ST"; fi
