# Presidential SI Challenge video (draft 2)

The project video for Canyons Connect and its on-device SI study helper.

## Watch it

- `output/Canyons_Connect_SI_Challenge_guide.mp4`: the full draft with the guide voice (2:52, 1920x1080).
- `output/Canyons_Connect_SI_Challenge_no_narration.mp4`: the same video with music only, for recording your own voice.
- `output/prompter.html`: open it in Chrome next to the no-narration video to record the lines yourself ("Follow the video" or "One line at a time").

## Read it

- `output/script.txt`: the script by section. `script.srt` holds the subtitles.
- `output/summary.md`: the script, sources, every visual, and the open questions ("For me to confirm or add").

## How it's made

- `demo/demo.mp4`: the real screen recording of the app (sample data, the SI answer is live). `scripts/record-demo.mjs` records it.
- `script-source.json` (lines), `visuals.json` (visual per line), `compose.html` (all scenes), `scripts/` (voice, timeline, render, mix, checks).
- Rebuild steps are at the end of `output/summary.md`.

Not in this repo: the Mixkit footage and music (`assets/`), the Pew screenshot, and the guide voice clips. The license doesn't allow sharing those files on their own, so download them again with the IDs listed in `summary.md` before rebuilding.
