#!/bin/bash
# Mix the guide voice + quiet music onto the rendered video.
# Outputs output/<Project>_SI_Challenge_guide.mp4 and _no_narration.mp4
set -e
cd "$(dirname "$0")/.."
DUR=$(python3 -c "import json;print(json.load(open('timeline.json'))['duration'])")
MUSIC=assets/music/mixkit-135.mp3
# voice: every line placed at its start time
python3 - <<'PY'
import json
tl = json.load(open('timeline.json'))
inputs, filters = [], []
for i, l in enumerate(tl['lines']):
    inputs += ['-i', f"audio/line{l['n']:02d}.mp3"]
    ms = int(round(l['start'] * 1000))
    filters.append(f"[{i}:a]aresample=48000,adelay={ms}|{ms}[a{i}]")
mix = ''.join(f"[a{i}]" for i in range(len(tl['lines'])))
filters.append(f"{mix}amix=inputs={len(tl['lines'])}:normalize=0,apad,atrim=0:{tl['duration']}[v]")
open('build/voice-args.txt', 'w').write('\n'.join(inputs))
open('build/voice-filter.txt', 'w').write(';'.join(filters))
PY
ffmpeg -y -v error $(cat build/voice-args.txt | tr '\n' ' ') -/filter_complex build/voice-filter.txt -map "[v]" -ac 2 build/voice.wav
# music: looped, quiet, faded
ffmpeg -y -v error -stream_loop -1 -i "$MUSIC" -t "$DUR" -af "aresample=48000,volume=0.08,afade=t=in:d=2,afade=t=out:st=$(python3 -c "print($DUR-3)"):d=3" -ac 2 build/music.wav
# music ducked under the voice for the guide version
ffmpeg -y -v error -i build/music.wav -i build/voice.wav -filter_complex \
  "[0:a][1:a]sidechaincompress=threshold=0.03:ratio=6:attack=20:release=400[duck];[duck][1:a]amix=inputs=2:normalize=0,alimiter=limit=0.95[out]" \
  -map "[out]" build/guide-audio.wav
P=Canyons_Connect
ffmpeg -y -v error -i build/video-noaudio.mp4 -i build/guide-audio.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest output/${P}_SI_Challenge_guide.mp4
ffmpeg -y -v error -i build/video-noaudio.mp4 -i build/music.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest output/${P}_SI_Challenge_no_narration.mp4
ls -la output/*.mp4
