#!/opt/homebrew/bin/python3.11
"""The City Without Time: edit assembly. Draws the title cards, encodes every segment the same way
(960x544, 24 fps, 48 kHz stereo) and concatenates them into picture.mp4. Music is mixed afterwards.
Usage: python3 build.py   (expects ../takes/clip-N.mp4, optional fixed/clip-N.mp4 overrides)"""
import subprocess, os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
TAKES = os.path.join(HERE, '..', 'takes')
SEG = os.path.join(HERE, 'seg'); os.makedirs(SEG, exist_ok=True)
W, H, FPS = 960, 544, 24
INK, PAPER = (8, 7, 6), (226, 214, 188)   # black ground, faded ivory letters
SERIF = '/System/Library/Fonts/Supplemental/Baskerville.ttc'
TITLE = '/System/Library/Fonts/Supplemental/Didot.ttc'

# (kind, value, length s, trim head s, fade in, fade out)
CARDS = {
  'c1': (['THE CITY', 'WITHOUT TIME'], 'title'),
  'c2': (['In the brass city of Orbis,', 'everything kept time', 'with the great clock.'], 'body'),
  'c3': (['At noon,', 'the bell did not ring.'], 'body'),
  'c4': (['That night.'], 'body'),
  'c5': (['THE END'], 'title'),
}
EDL = [('card', 'c1', 4.5, 0, 1.0, 0.8), ('card', 'c2', 6.0, 0, 0.6, 0.6)]
TRIM = {2: 1.5, 3: 0.25, 4: 0.75, 17: 1.0, 25: 0.5}            # seconds cut from the head of a clip
EDL += [('clip', k, None, TRIM.get(k, 0), 0.6 if k == 1 else 0, 0.6 if k == 5 else 0) for k in range(1, 6)]
EDL += [('card', 'c3', 4.0, 0, 0.6, 0.6)]
END = {12: 3.75, 15: 4.25, 20: 2.5, 21: 4.1, 28: 3.5}             # use the clip only up to this second
STILLS = {7: 'frozenv', 19: 'windowv'}           # frozen-world shots: one frame from a generated clip, slow push-in
SKIP = {12}                                      # shots dropped in the edit
for k in range(6, 27):
    if k in SKIP: continue
    if k in STILLS: EDL.append(('still', STILLS[k], 5.0, 0, 0, 0)); continue
    EDL.append(('clip', k, END.get(k), TRIM.get(k, 0), 0, 0.8 if k == 26 else 0))
EDL += [('card', 'c4', 3.5, 0, 0.6, 0.6)]
EDL += [('clip', 27, None, 0, 0.6, 0), ('clip', 28, END[28], 0, 0, 0), ('clip', 29, None, 0, 0, 2.0)]
EDL += [('card', 'c5', 4.0, 0, 1.0, 1.5)]

def card_png(name):
    lines, kind = CARDS[name]
    im = Image.new('RGB', (W, H), INK); d = ImageDraw.Draw(im)
    # silent-film intertitle: two thin inner rules
    for m, w in ((34, 2), (44, 1)):
        d.rectangle([m, m, W - m, H - m], outline=PAPER, width=w)
    size = 64 if kind == 'title' else 40
    f = ImageFont.truetype(TITLE if kind == 'title' else SERIF, size)
    gap = int(size * (1.25 if kind == 'title' else 1.45))
    y0 = H / 2 - gap * (len(lines) - 1) / 2
    for i, t in enumerate(lines):
        if kind == 'title': t = ' '.join(t)   # letter-space the title
        d.text((W / 2, y0 + i * gap), t, font=f, fill=PAPER, anchor='mm')
    p = os.path.join(SEG, f'{name}.png'); im.save(p); return p

def run(args):
    subprocess.run(['ffmpeg', '-nostdin', '-v', 'error', '-y'] + args, check=True)

ENC = ['-c:v', 'libx264', '-crf', '16', '-preset', 'slow', '-pix_fmt', 'yuv420p', '-r', str(FPS),
       '-c:a', 'aac', '-b:a', '192k', '-ar', '48000', '-ac', '2']

def vfade(dur, fi, fo):
    f = []
    if fi: f.append(f'fade=t=in:st=0:d={fi}')
    if fo: f.append(f'fade=t=out:st={dur - fo:.3f}:d={fo}')
    return f

segs = []
for n, (kind, val, dur, ss, fi, fo) in enumerate(EDL):
    out = os.path.join(SEG, f'{n:02d}.mp4'); segs.append(out)
    if kind == 'card':
        vf = ','.join(['format=yuv420p'] + vfade(dur, fi, fo))
        run(['-loop', '1', '-framerate', str(FPS), '-t', str(dur), '-i', card_png(val),
             '-f', 'lavfi', '-t', str(dur), '-i', 'anullsrc=r=48000:cl=stereo',
             '-vf', vf, '-shortest'] + ENC + [out])
    elif kind == 'still':
        # a still frame with a very slow push-in (upscale first so zoompan does not stair-step)
        src = os.path.join(HERE, '..', 'refs', val, 'image.png'); nf = int(dur * FPS)
        vf = (f'scale=3840:-1,zoompan=z=\'1+0.07*on/{nf}\':x=\'iw/2-(iw/zoom/2)\':y=\'ih/2-(ih/zoom/2)\':'
              f'd={nf}:s={W}x{H}:fps={FPS},format=yuv420p')
        run(['-loop', '1', '-i', src, '-f', 'lavfi', '-t', str(dur), '-i', 'anullsrc=r=48000:cl=stereo',
             '-vf', vf, '-frames:v', str(nf), '-t', str(dur)] + ENC + [out])
    else:
        src = os.path.join(TAKES, f'clip-{val}.mp4')
        fx = os.path.join(HERE, 'fixed', f'clip-{val}.mp4')   # a version fixed in the edit (composite, region freeze)
        if os.path.exists(fx): src = fx
        full = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                                              '-of', 'csv=p=0', src]))
        d = min(full, dur or full) - ss
        vf = ','.join([f'scale={W}:{H}', 'setsar=1', 'format=yuv420p'] + vfade(d, fi, fo))
        # 50 ms audio fades at every cut to avoid clicks
        af = f'aresample=48000,afade=t=in:st=0:d={fi or 0.05},afade=t=out:st={d - (fo or 0.05):.3f}:d={fo or 0.05}'
        run(['-ss', str(ss), '-i', src, '-vf', vf, '-af', af, '-t', f'{d:.3f}'] + ENC + [out])

lst = os.path.join(SEG, 'list.txt')
open(lst, 'w').write(''.join(f"file '{s}'\n" for s in segs))
pic = os.path.join(HERE, 'picture.mp4')
run(['-f', 'concat', '-safe', '0', '-i', lst, '-c', 'copy', pic])
total = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', pic]))
print(f'picture.mp4 {total:.1f}s, {len(segs)} segments')
