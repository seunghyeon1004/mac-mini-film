# A short film rendered on four Mac minis

**The City Without Time** is a 2½-minute silent fantasy: at noon a brass city freezes, and only a
clockmaker and her mechanical sparrow still move. Every shot was generated locally with the
MiniMax H3 video model, split across four Mac mini M4 Pro (24 GB each) wired together with
Thunderbolt 5 cables. No cloud GPU, no ComfyUI, rendered overnight while the Macs were otherwise idle.

**[Watch the film](https://seunghyeon1004.github.io/film/#city)**

![Twenty frames from the film](media/contact-sheet.jpg)

This repository holds what it took: the scripts that run the rig, the pipeline from shot list to
finished cut, and notes on what the model does and does not do when you direct it.

## What is in here

| Path | What it does |
|---|---|
| `rig/render.sh` | Renders a folder of shot prompts overnight: waits for a start window, enough workers and normal memory pressure; kills and retries a clip whose log goes silent; skips clips that already exist |
| `rig/worker.sh`, `rig/hosts.sh`, `rig/config.example.sh` | Worker start-up and the name trick that makes a six-cable full mesh work (each Mac resolves the same worker name to its own direct link) |
| `rig/linkwatch.sh` | Each Mac logs its own Thunderbolt links once a minute, to tell a bad cable from a bad Mac |
| `rig/mmh3-local.patch` | Two small patches to [mmh3](https://github.com/niw/mmh3): give the leader a smaller share of the steps, and stream every DiT block from the SSD |
| `film/shotlist.txt` | The 29 shots: references, one-line summary, shot direction, sound |
| `film/make_prompts.py` | Turns the shot list into H3 reference-to-video prompts |
| `film/build.py` | Assembles the cut: title cards, trims, held frames, fixed shots, one encode for every segment |
| `film/freeze-world.sh`, `film/personmask.swift` | Freezes a whole street around one moving person (below) |
| `notes/rig.md` | Memory, network and stability lessons, with the measurements |
| `notes/directing.md` | What H3 does with your words: what worked, what failed, and the workaround for each |

## Numbers

- **60 times.** The data four Macs exchange in one diffusion step took 499 s over 1 GbE and 8 s over
  a direct Thunderbolt 5 cable. The bottleneck was the cable, not the GPU.
- **50 GB model, 24 GB Macs.** The text encoder and the DiT take turns, and the DiT streams from the
  SSD block by block. Streaming everything was no slower than keeping 14 GB resident (324 s against
  330 s), and it ended the swapping.
- **About 30 minutes a shot** at 960x544 with reference pictures, so eight to ten shots a night.
  A 3-second test clip at 672x384 took 338 s on one Mac, 209 s on two and 165 s on three.

## Freezing the world

The story needs a street where everyone stands frozen while the heroine walks through. The model
animates every person it sees, whatever the prompt says ("frozen like a photograph", "like statues",
frozen reference pictures: all tried, all moved), and it drifts the camera, so freezing regions in
the edit was not possible either.

What worked: render the shot as usual, cut the heroine out of every frame with the person
segmentation built into macOS, paint her out of one frame to get a still plate, and put her back on
it. The street holds completely still, and only she moves.

```sh
bash film/freeze-world.sh clip.mp4 plate.png frozen.mp4
```

No model to download and nothing to install beyond ffmpeg and the Xcode command line tools.

## Running it yourself

You need [mmh3](https://github.com/niw/mmh3) built on every Mac (this used commit `cf3826b` with
`rig/mmh3-local.patch`), the MiniMax H3 weights on every Mac (about 50 GB, plus 22 GB for
reference-to-video), and Thunderbolt cables between every pair of Macs with Thunderbolt Bridge off.
Copy `rig/config.example.sh` to `rig/config.sh`, run `rig/hosts.sh` on each Mac, start
`rig/worker.sh` on each worker from Terminal.app, then on the leader:

```sh
cd film && mkdir -p shots && cd shots && python3 ../make_prompts.py && cd ../..
RUN=takes bash rig/render.sh film/shots
```

`make_prompts.py` expects reference pictures under `film/refs/<name>/image.png`; three of them are
included as JPEGs to show the look. The MiniMax H3 weights have their own license, including
territories where use needs permission; check it before you download them.

## License

Code and notes: MIT. The film and its images are not covered by that license.
