#!/bin/bash
# Seek-friendly 1080p copies of the stock clips used in the video.
cd "$(dirname "$0")/.."
mkdir -p assets/clips
for id in 39780 50133 28325 28321; do
  [ -f assets/clips/$id.mp4 ] || ffmpeg -y -v error -i assets/footage/mixkit-$id.mp4 -t 12 -an \
    -vf "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,fps=30" \
    -c:v libx264 -crf 18 -g 15 -pix_fmt yuv420p assets/clips/$id.mp4
done
ls -la assets/clips
