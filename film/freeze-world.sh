#!/bin/bash
# Freeze the world around one moving person.
#
# Video models animate every person they see. When a shot needs a crowd frozen in place and only the
# lead moving, generate the shot normally, then put the lead back onto a still plate of the street.
#
# Usage: bash freeze-world.sh clip.mp4 plate.png out.mp4
#   clip.mp4   the generated shot (the lead moves, and so does everything else)
#   plate.png  one frame of that shot with the lead painted out, same size as the clip
#              (any inpainting tool works; pick the frame where the lead touches something
#              in the background, so the touch lines up)
#   out.mp4    the plate, perfectly still, with only the lead moving over it
#
# Needs: ffmpeg, Swift (Xcode command line tools), macOS 14 or later.
set -euo pipefail
CLIP=$1; PLATE=$2; OUT=$3
HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/f"
ffmpeg -nostdin -v error -i "$CLIP" "$W/f/%04d.png"
swift "$HERE/personmask.swift" "$W/f" "$W/m"
SIZE=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 "$CLIP")
FPS=$(ffprobe -v error -select_streams v:0 -show_entries stream=r_frame_rate -of csv=p=0 "$CLIP")
# Harden the soft mask a little and erode one pixel, so the old background does not leak around the edges.
ffmpeg -nostdin -v error -y -loop 1 -framerate "$FPS" -i "$PLATE" -framerate "$FPS" -i "$W/f/%04d.png" \
  -framerate "$FPS" -i "$W/m/%04d.png" -i "$CLIP" -filter_complex \
  "[2:v]format=gray,scale=${SIZE/x/:},lutyuv=y='clip((val-90)*2.2,0,255)',erosion,gblur=sigma=1[mk];
   [0:v]scale=${SIZE/x/:}[bg];[1:v][mk]alphamerge[fg];[bg][fg]overlay=shortest=1,format=yuv420p[v]" \
  -map "[v]" -map '3:a?' -c:v libx264 -crf 14 -c:a copy -shortest "$OUT"
echo "wrote $OUT"
