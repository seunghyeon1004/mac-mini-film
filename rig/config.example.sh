# Copy to config.sh and edit. Every Mac uses the same file.
#
# The rig: one leader (runs the job, encodes the prompt, decodes the video) and three workers
# (run the diffusion steps). Every pair of Macs has its own Thunderbolt cable and its own /24.
# Thunderbolt Bridge stays OFF on every Mac: with a cable loop it causes a network storm.

export MMH3=$HOME/mmh3/target/release/mmh3     # built from https://github.com/niw/mmh3 (commit cf3826b) + mmh3-local.patch
export MMH3_MODELS=$HOME/mmh3/models           # MiniMax H3 weights, about 50 GB per Mac (+22 GB for ref2va)
export MMH3_PORT=7833

# Worker names. The leader passes these strings to every other worker unchanged,
# so each Mac must resolve the same name to its own direct-link address (see hosts.sh).
export WORKERS="node1 node3 node4"

# Short host name -> the lines this Mac writes into /etc/hosts.
# Example for a 4-Mac full mesh on 10.77.<pair>.<node>:
hosts_for() {
  case "$1" in
    mac2) echo "10.77.12.1 node1"; echo "10.77.23.3 node3"; echo "10.77.24.4 node4" ;;
    mac1) echo "10.77.13.3 node3"; echo "10.77.14.4 node4" ;;
    mac3) echo "10.77.13.1 node1"; echo "10.77.34.4 node4" ;;
    mac4) echo "10.77.14.1 node1"; echo "10.77.34.3 node3" ;;
  esac
}
# Short host name -> the address its worker listens on for the leader (its link to the leader).
listen_for() {
  case "$1" in mac1) echo 10.77.12.1 ;; mac3) echo 10.77.23.3 ;; mac4) echo 10.77.24.4 ;; esac
}

# The ssh alias of the Mac running each worker, used to read its memory pressure before a clip
# (print nothing to skip the check).
ssh_for() { case "$1" in node1) echo mac1 ;; node3) echo mac3 ;; node4) echo mac4 ;; esac; }

# Can worker A reach worker B over their own cable? render.sh leaves one of them out if not.
# Workers talk to each other on ports the leader hands out, not on MMH3_PORT, so this pings the
# direct link from A's Mac.
peer_ok() {
  local ip; case "$1-$2" in
    node1-node3) ip=10.77.13.3 ;; node1-node4) ip=10.77.14.4 ;; node3-node4) ip=10.77.34.4 ;; *) return 0 ;;
  esac
  ssh -n -o ConnectTimeout=5 "$(ssh_for "$1")" "ping -c1 -t2 $ip" >/dev/null 2>&1
}

# Only start a clip inside this window (HHMM). Other jobs on these Macs run in the daytime.
export START_FROM=0030 START_UNTIL=0430
