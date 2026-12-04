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
# Short host name -> the address its worker listens on (one of its own Thunderbolt addresses).
listen_for() {
  case "$1" in mac1) echo 10.77.12.1 ;; mac3) echo 10.77.23.3 ;; mac4) echo 10.77.24.4 ;; esac
}

# SSH aliases used to read memory pressure on each worker before a clip starts (empty to skip).
export WORKER_SSH="mac1 mac3 mac4"

# Only start a clip inside this window (HHMM). Other jobs on these Macs run in the daytime.
export START_FROM=0030 START_UNTIL=0430
