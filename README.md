# The City Without Time: a 2½-minute film made on four Mac minis

A dialogue-free fantasy short, AI-generated locally with the MiniMax H3 video model on four
Mac mini M4 Pro (24 GB each) cabled together with Thunderbolt 5. A 50 GB model on 24 GB machines,
no cloud GPU, rendered between 00:30 and about 05:00, eight to ten shots a night.

[![Ida touches a pigeon frozen in mid-air](media/poster.jpg)](https://seunghyeon1004.github.io/film/#city)

**▶ [Watch the film (2 min 36 s)](https://seunghyeon1004.github.io/film/#city)**

At noon a brass city freezes, and only a clockmaker and her mechanical sparrow still move.
Twenty-two of the 28 shots are generated clips, trimmed (in two of them one small region is held
still). Two are single frames held from generated clips, and four are composited so the street stays
frozen (below). Sound effects come
from the model; the music was generated locally.

## Freeze a crowd, keep one person moving

![Left: the shot as generated, everything moves. Right: the same shot with the street frozen.](media/freeze.gif)

*Left, as generated: the pigeons fly, people walk, the boy pushes his hoop. Right, the same shot after
`freeze-world.sh`: the street holds still, and only she and the sparrow move.*

The story needs a street where everyone stands frozen while the heroine walks through. The model
animates every person it sees, whatever the prompt says. "Frozen like a photograph", "like statues"
and frozen reference pictures all came out moving. It also drifts the camera, so freezing regions in
the edit did not work either.

What worked: cut the heroine out of every frame with the person segmentation built into macOS, paint
her out of one frame to get a still plate, and put her back on it.

```sh
bash film/freeze-world.sh clip.mp4 plate.png frozen.mp4
```

It works on any video, needs macOS 14 or later, ffmpeg and the Xcode command line tools, and
downloads no model. You make the plate with any inpainting tool.

## Numbers

<p><img src="media/rig-front.jpg" width="49%" alt="Illustration of the four Mac minis from the front"> <img src="media/rig.jpg" width="49%" alt="Illustration of the four Mac minis from behind, their Thunderbolt ports joined pair by pair"></p>

*Illustrations, generated, front and back: the wiring is the real one (four Mac minis, each using its three Thunderbolt
ports for a cable to every other one, six cables in all); the picture is not a photo of the actual desk.*


- **A 50 GB model on 24 GB Macs, and streaming was free.** The text encoder (25 GB) and the DiT
  (20 GB) take turns, and the DiT streams from the SSD block by block. Streaming every block was no
  slower than keeping 14 GB resident (324 s against 330 s), and it ended the swapping.
- **The cable.** The data four Macs exchange in one diffusion step took 499 s over 1 GbE and 8 s over
  a direct Thunderbolt 5 cable. Over 1 GbE the cable is the bottleneck; over Thunderbolt 5 it stops
  being one.
- **Scaling.** A 3-second test clip (73 frames, 672x384, 4 steps) took 338 s on one Mac, 209 s on two
  and 165 s on three. A 5-second clip took 248 s at best on four.
- **The film used a slower setup on purpose.** At 248 s the leader swapped 1.5 to 2 GB. Giving all
  the steps to the three workers took 328 s with no swap on any Mac; the film ran a variant where the
  leader takes a small share again (`MMH3_RANK_SCALE` in the patch). These Macs have other jobs in the
  day. At the film's settings (960x544, 8 steps, reference pictures) a shot took about
  24 to 33 minutes.

Details and the rest of the measurements: [notes/rig.md](notes/rig.md).

## Directing a video model

[notes/directing.md](notes/directing.md) lists what H3 did with the words, checked on 82 renders.
A few of the lessons:

- **Lens names become objects.** "On a 35mm lens" drew a lens in the scene.
- **One action per clip.** "The rope comes loose, then falls into the water" stopped after the first.
- **A reference picture sets the style, not only the layout.** A stylised reference turned a photoreal
  shot into animation. The fix was to use a frame from a generated clip as the next reference.
- **Describe the state, not the event.** "The apples spill" made frozen apples fall.

## What is in here

| Path | What it does |
|---|---|
| `film/freeze-world.sh`, `film/personmask.swift` | The crowd freeze above |
| `film/shotlist.txt` | The 29 shots: references, one-line summary, shot direction, sound |
| `film/make_prompts.py` | Turns the shot list into H3 reference-to-video prompts |
| `film/build.py` | Assembles the cut: title cards, trims, held frames, fixed shots, one encode for every segment |
| `rig/render.sh` | Renders a folder of shot prompts overnight. Waits for a start window, enough workers and normal memory pressure; retries a clip whose log goes silent; skips clips that already exist |
| `rig/worker.sh`, `rig/hosts.sh`, `rig/config.example.sh` | Worker start-up, and the naming that makes a six-cable full mesh work |
| `rig/linkwatch.sh` | Each Mac logs its own Thunderbolt links once a minute, to tell a bad cable from a bad Mac |
| `rig/mmh3-local.patch` | Two small patches to [mmh3](https://github.com/niw/mmh3): a smaller share of the steps for the leader, and streaming every DiT block from the SSD |

![Twenty frames from the film](media/contact-sheet.jpg)

## Running it yourself

You need:
- [mmh3](https://github.com/niw/mmh3), the Rust and Metal engine for H3, built on every Mac. This used
  commit `cf3826b` with `rig/mmh3-local.patch`.
- The MiniMax H3 weights on every Mac: about 50 GB, plus 22 GB for reference-to-video. The LoRA file
  name says "comfyui" because that is the format it ships in; ComfyUI itself is not used.
- A Thunderbolt cable between every pair of Macs, with Thunderbolt Bridge off.

The worker has no authentication. Only ever let it listen on a direct Thunderbolt link address, never on
a LAN or Wi-Fi address.

Then:
1. Copy `rig/config.example.sh` to `rig/config.sh` and edit it.
2. Run `rig/hosts.sh` on each Mac.
3. Start `rig/worker.sh` on each worker from Terminal.app.
4. On the leader:

```sh
cd film && mkdir -p shots && cd shots && python3 ../make_prompts.py && cd ../..
RUN=takes bash rig/render.sh film/shots
```

You supply your own reference pictures as `film/refs/<name>/image.png`, one for each letter used in
`shotlist.txt`. The three JPEGs in `film/refs/` are samples showing the look. The two held frames in `build.py`
(`STILLS`) are frames you export by hand from generated clips into `film/refs/<name>/image.png`. The MiniMax H3 weights
have their own license, including territories where use needs permission; check it before you
download them.

## License

Code and notes: MIT. mmh3 is (c) Yoshimasa Niwa, MIT; only a patch to it is included, no mmh3 source.
The film, its frames and the images in `media/` and `film/refs/`: (c) 2026 Seunghyeon, all rights
reserved. The MiniMax H3 model license applies to the model and its weights; see `NOTICE`. Powered by MiniMax H3.
