# Directing MiniMax H3: what worked and what did not

Only what was checked on real renders (82 clips: two 30-second tests, benchmarks and one 2½-minute film).
Film clips are 5 seconds. Shot numbers refer to `film/shotlist.txt`.

## Works

- **One camera move, with a speed and an end point.** Push-in, descent, locked-off, side tracking and
  a crane up to a top-down view all landed: "slowly pushes straight in toward the glowing window until
  the window fills the frame".
- **The shot first.** Start the description with the shot ("Low-angle wide shot at ground level,
  camera resting on the cobblestones...").
- **Light changes.** "The sun rises behind the ridge, golden light slowly spreads" on a locked-off
  camera was perfect. Light and atmosphere words (blue hour, mist, lantern light) come out almost as
  written.
- **Moving toward what is already visible.** Safe. Revealing something that is not yet in frame is not
  (see below).
- **Chaining clips by the last frame.** Pass the previous clip's last frame as the next clip's first
  frame, and 5-second pieces join without a seam. Start a new clip without it when you want a cut.
- **Static camera plus a direction of travel.** "Static, locked-off ... the boat crosses left to right":
  the camera stays put, only the boat moves.

## Fails, and the workaround

- **Lens names become objects.** "On a 35mm lens" drew a lens in the scene. Describe the picture
  instead: "shallow depth of field, soft background".
- **Two actions in one clip.** "The rope comes loose, then falls into the water" stopped after the
  first. One action per clip.
- **Revealing a new place in 5 seconds.** "Pull back to reveal the whole village": the place melts and
  rebuilds mid-shot. Start with the subject already partly in frame, or cut to it.
- **"Frozen like a photograph", "time has stopped".** People and pigeons kept moving, in every wording
  tried. A frozen state has to be in the reference picture, and even then a crowd gets animated.
  What finally worked was compositing (next section).
- **Reference pictures set the composition and the style.** The first frame copies the reference's
  framing; a reference from a different angle starts there and morphs. A stylised reference (a 3D
  render look) turned a photoreal shot into animation. Fix: use a frame from an actual generated clip
  as the reference for the next shot, so the style carries over.
- **A character reference with a grey studio background** gives a grey studio background in close-ups
  unless a location reference is also passed.
- **The first 0.5 s may jump.** Even with "static camera", one shot started on the reference framing
  and pulled back fast. Treat the first half second as handles and trim in the edit.
- **Motion words get animated.** "The apples spill" made the frozen apples fall. "Comes round again"
  produced the same person twice on a spiral staircase. Describe the state, not the event.

## Fixing it in the edit

- **One element moves when it should not** (a bird's head before its cue, a pigeon wobbling): if the
  camera is locked off, freeze that region from one frame with a feathered overlay.
- **A frozen crowd with one person moving** (shots 8 to 11): the model animated the crowd and drifted
  the camera, so region freezing was impossible. Instead: cut the lead out of every frame with the
  person segmentation built into macOS (`film/personmask.swift`), paint the lead out of one frame to
  get a still plate, and lay the lead back over the plate (`film/freeze-world.sh`). For a small prop that
  leaves the person (the sparrow taking off), add a soft circular mask that follows its path.
- **A frozen-world still that looks generated.** A painted still read as "AI image" next to the
  footage. A single frame taken from a generated clip did not.

## Bookkeeping

- **Check the prompt files, not only the template.** For a week, the substitution in `make_prompts.py`
  only knew the original reference letters, so newer ones were sent as a literal `<F>` inside the shot
  direction. The reference pictures still went in, which hid the bug.
