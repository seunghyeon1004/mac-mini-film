# Running a 50 GB video model on four 24 GB Mac minis

Lessons from November 2026, measured on four Mac mini M4 Pro (24 GB each) running
[mmh3](https://github.com/niw/mmh3), a Rust and Metal inference engine for MiniMax H3.

## Memory

- **A 50 GB model fits on a 24 GB Mac because it is never all loaded at once.** The text encoder (25 GB)
  runs and unloads, then the DiT (20 GB) loads, and whatever does not fit streams from the SSD block
  by block. "keeping 8 of 52 DiT blocks" in the log means 44 blocks are read from disk every step.
  On this setup the SSD is effectively part of the memory.
- **Splitting the job splits the activations, not the model.** mmh3 shards the video tokens across
  machines (Ulysses sequence parallelism); every machine still holds the whole DiT. Disk and model
  size stay the same per Mac no matter how many Macs you add. Per Mac: text encoder 25 GB, DiT 20 GB,
  VAE 3.2 GB, FastH3 patch 2.5 GB, plus about 22 GB for the reference (ref2va) DiT.
- **Keeping less in memory was not slower.** Worker budget 14 GB (8 blocks resident): 330 s, 2.4 GB of
  swap. Budget 6 GB (everything streamed): 324 s, no swap. Step time is set by compute and the network;
  SSD reads hide behind them. Resident blocks only push other apps on the same Mac into swap.

## Network

- **Over 1 GbE the cable is the bottleneck.** The data exchanged in one step took 499 s over 1 GbE
  and 8 s over a direct Thunderbolt 5 cable, about 60 times faster. Over Thunderbolt 5 it stops being
  the bottleneck.

| Link | Round trip | 512 MiB both ways | One step's exchange (23.5 GB) |
|---|---|---|---|
| Loopback | 0.04 ms | 5.20 GB/s | 9.65 s |
| 1 GbE | 2.0 ms | 0.09 GB/s | 499.57 s |
| Thunderbolt 5, direct cable | 0.06 to 0.12 ms | 4.81 to 5.70 GB/s | 8.13 s |

Loopback is not faster than the cable here. Both ends of that probe ran on the same Mac, sharing
its CPU and memory bandwidth, which is the likely reason.

- **Give workers names, and let each Mac resolve them its own way.** The leader passes worker
  addresses to the other workers exactly as written. With six cables and a subnet per pair, the same
  worker has a different address from each Mac. So the leader uses names (`node3`), and each Mac's
  `/etc/hosts` maps the name to its own direct link (`rig/hosts.sh`).
- **macOS traps.** Thunderbolt Bridge with a cable loop causes a network storm; keep it off. A process
  started over ssh has no Local Network permission, so its connections fail with "No route to host";
  start workers from Terminal.app. The application firewall silently blocks an ad-hoc signed binary:
  the TCP connection looks established and the worker never answers. Allow the binary again after
  every rebuild.
- **Watch the cables too.** Each Mac logged its own links once a minute (`rig/linkwatch.sh`). One cable
  dropped 13 times in one night; both ends logged the drops at the same minutes, so it was the cable.

## Speed

A 3-second test clip (73 frames), 672x384, 4 steps:

| Setup | Clip to MP4 |
|---|---|
| 1 Mac | 338.2 s |
| 2 Macs | 209.0 s |
| 3 Macs | 164.8 s |

A 5-second clip (124 frames, 5.17 s), 672x384, 4 steps:

| Setup | Clip to MP4 | Notes |
|---|---|---|
| 3 Macs (leader + 2 workers) | 271.7 s | |
| 4 Macs, leader also decoding | 248.0 s | fastest |
| 4 Macs, low load | 327.6 s | no swap on any Mac; used for every film |

The film itself was rendered at 960x544, 8 steps, with reference pictures: about 24 to 33 minutes
per clip, so one night (00:30 to about 05:00) gives eight to ten shots.

- **Fastest is not best.** 248 s came with 1.5 to 2 GB of swap on the leader; slowing to 327 s brought
  swap to zero. Workers run only diffusion steps, the leader encodes and decodes, and a worker unloads
  its model after 60 idle seconds. These Macs have other jobs in the day, so renders start only after
  midnight.

## Quiet failures

- **The dangerous failures stop without an error.** A firewall that accepts and never answers. A
  missing patch file that made the job quietly fall back to one Mac. An octal parsing bug in a time
  check (`0905` in bash arithmetic) that meant the wait condition never fired. A leader waiting forever
  on one lost worker.
- **Watch from outside instead of waiting.** `rig/render.sh` checks when the log last changed; eight
  silent minutes means kill and retry. One wait without a timeout can hold the whole night.
- **Do not edit a running bash script in place.** bash reads the file as it runs. Write a copy and
  `mv` it over the original; the running job keeps reading the old file.
- **Commands inside `while read` loops eat its input.** ssh and ffmpeg read stdin, so the loop handled
  only the first line. Use `ssh -n`, `< /dev/null`, `ffmpeg -nostdin`.
- **Bugs hide on paths you have not used yet.** A bug in joining hard cuts did not show in the first
  film because it had no hard cuts. Test a feature with input that actually uses it.
