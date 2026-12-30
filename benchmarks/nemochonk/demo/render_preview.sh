#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
W=${W:-1920}; H=${H:-1080}; FPS=${FPS:-60}; OUT=${OUT:-preview.mp4}
mkdir -p build
# The packed executable generates the original score without any audio files.
./pelican --audio build/score.wav
# Raw RGB frames go straight into the encoder; no frame files are retained.
EGL_PLATFORM=surfaceless ./pelican --raw "$W" "$H" "$FPS" 0 82 \
| ffmpeg -y -hide_banner -loglevel warning \
  -f rawvideo -pix_fmt rgb24 -s:v "${W}x${H}" -r "$FPS" -i pipe:0 \
  -i build/score.wav \
  -c:v libx264 -preset veryfast -crf 18 -profile:v high -level 4.2 -pix_fmt yuv420p \
  -c:a aac -b:a 192k -ar 48000 -ac 2 -t 82 -movflags +faststart \
  -metadata title='Pelican / Infinite Graphics' "$OUT"
ffprobe -v error -show_entries format=duration,size:stream=codec_name,width,height,r_frame_rate,sample_rate,channels -of default=noprint_wrappers=1 "$OUT"
