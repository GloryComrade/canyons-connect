"""Write output/summary.md from timeline.json + the notes below."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tl = json.load(open(os.path.join(ROOT, "timeline.json")))
mmss = lambda x: f"{int(x // 60)}:{x % 60:04.1f}"
VIS = {
 "stat-pew": "Evidence card: \"7 in 10\" big number beside a screenshot of the Pew Research page, with the sentence highlighted (\"Pew Research Center, 2025\").",
 "scattered-apps": "Animated diagram: one student linked to three separate apps (Homework in Canvas, Grades in Skyward, Club news in group chats).",
 "footage-28321": "Mixkit footage: a frustrated student studying his notes at school.",
 "footage-39780": "Mixkit footage: a girl woken by messages arriving on her phone.",
 "title-solution": "Opening title card: Canyons Connect, tagline, \"Created by Ryan Cheng & John Hogan · Grade 11\".",
 "footage-50133": "Mixkit footage: a student studying at night.",
 "demo-glimpse": "First look at the real SI study helper answer (screen recording).",
 "demo-home": "Screen recording: Home on Tuesday evening (greeting, quick actions, study helper card). Label: Whole school day, one screen.",
 "demo-due": "Screen recording: Due soon list (overdue problem set, lab report due tonight). Label: Due soon, most urgent first.",
 "demo-grades": "Screen recording: Grades screen with all six classes. Label: Every grade on one screen.",
 "demo-open": "Screen recording: opening the SI study helper and turning it on. Label: The SI study helper.",
 "demo-ask": "Screen recording: typing \"What should I work on tonight?\". Label: Ask in plain words.",
 "demo-thinking": "Screen recording: the SI starts answering on the laptop. Label: SI runs on this laptop.",
 "demo-answer": "Screen recording: the real answer streams in (lab report first, then the overdue problem set). Label: A plan in seconds.",
 "demo-data": "Screen recording: \"What the helper sees\" opened, showing the exact note the SI read. Label: See exactly what SI used.",
 "demo-plan": "Screen recording: the finished plan. Label: Ready to start tonight.",
 "flow": "Animated flow diagram: Your homework & grades → A short note → SI on your laptop → Your plan.",
 "stack": "Technology stack: Canyons Connect (Flutter web) / WebLLM / WebGPU / Llama 3.2 3B, with No server, No API key.",
 "timeline": "Timeline: App built in Flutter → SI helper added → Small model gave vague plans (Qwen 2.5 1.5B) → Switched to Llama 3.2 3B → 21 automated tests pass.",
 "stat-testers": "Big number card: 20 students in my grade tested the app (before the SI helper), with \"Next: they test the SI study helper\".",
 "cards": "Responsible SI cards: Privacy, Accuracy, Transparency, Safety.",
 "footage-28325": "Mixkit footage: two students studying together in a school corridor.",
 "impact-goals": "Goal cards marked \"Not measured yet\": Fewer missed assignments, Less late-night stress.",
 "impact-measure": "Planned before/after survey of the testers about missed due dates (marked \"Planned\").",
 "compare": "Comparison: SI on a server vs SI on the student's device (where data goes, cost per student).",
 "closing": "Closing card: Canyons Connect, \"Scattered apps → one clear plan\", then the link canyons-connect-dbd53c.web.app.",
}
out = []
w = sum(len(l["text"].split()) for l in tl["lines"])
out.append(f"# Canyons Connect: SI Challenge video\n\n**Length:** {mmss(tl['duration'])} · **Words:** {w} · **Lines:** {len(tl['lines'])} · 1920x1080, 30 fps\n")
out.append("## Files in output/\n")
out.append("- `Canyons_Connect_SI_Challenge_guide.mp4`: the video with the guide voice (edge-tts, en-US-AndrewMultilingualNeural, rate -24%).\n"
           "- `Canyons_Connect_SI_Challenge_no_narration.mp4`: same video with subtitles and music, no voice.\n"
           "- `script.json`, `script.srt`, `script.txt`: every line with its section, visual and start/end time.\n"
           "- `prompter.html`: teleprompter for recording yourself (see below).\n")
out.append("## Script\n")
for s in tl["sections"]:
    out.append(f"### {s['title']} ({mmss(s['start'])} to {mmss(s['end'])}, {s['length']:.0f} s)\n")
    for l in tl["lines"]:
        if l["section"] == s["id"]:
            out.append(f"- `{mmss(l['start'])}` {l['text']}")
    out.append("")
out.append("## What each visual shows\n")
seen = []
for sh in tl["shots"]:
    if sh["visual"] not in seen:
        seen.append(sh["visual"])
        out.append(f"- `{mmss(sh['start'])}` **{sh['visual']}**: {VIS.get(sh['visual'], '')}")
out.append("""
## Sources

- Pew Research Center, 2025. "Pressures teens are facing" (part of *The Gender Gap in Teen Experiences*, March 13, 2025): "Roughly seven-in-ten teens (68%) say they face a great deal or fair amount of pressure to get good grades." U.S. teens ages 13 to 17. https://www.pewresearch.org/social-trends/2025/03/13/pressures-teens-are-facing/
- Stock footage, Mixkit (free license), 2026 download: clips 28321, 39780, 50133, 28325. https://mixkit.co/free-stock-video/
- Music: "Digital Clouds", Mixkit (free license), track 135. https://mixkit.co/free-stock-music/
- SI model: Llama 3.2 3B Instruct (Meta, Llama 3.2 Community License), run by WebLLM 0.2.89 (MLC, Apache-2.0) on WebGPU. https://github.com/mlc-ai/web-llm
- Product: Canyons Connect, shown with its built-in sample data (student "Maya Ramirez" is made up). The SI answers in the demo are real output recorded on a MacBook Air, with the app's clock set to Tuesday 7:30 PM.

## How to record your own voice

1. In Terminal: `cd` into `si-video/output`, then run `python3 -m http.server`.
2. In Chrome open http://localhost:8000/prompter.html and press **Turn on camera & mic** (allow both). Put the browser near the camera.
3. **Follow the video:** wear headphones, press the button, 3-2-1, then the no-narration video plays and recording starts with it. The current line is large at the top, the next line below. Recording time equals video time.
4. **One line at a time:** press Space to start a line, Space when you finish, R to redo the line.
5. When you finish (or press Stop & save), Chrome downloads `my_recording.webm` and `my_recording_timing.json` (mode, and each line's number, start and end in the recording).

## For me to confirm or add

- **John Hogan's grade.** The title card says "Created by Ryan Cheng & John Hogan · Grade 11". Change it if John is in another grade.
- **The 20 testers** tried the app before the SI helper existed, so the video only says they tested the app. If you have their feedback or any result (for example "most said they'd use it daily"), send it and I'll add it.
- **SI helper testing:** not tested with students yet; the video says "Next, they'll try the SI helper." The before/after survey and goals are marked as planned.
- **The demo uses sample data** (made-up student "Maya"), shown in a window labelled "demo with sample data". The live site has the SI helper too, but signing in there needs Google sign-in turned on in Firebase.
- **The SI makes mistakes sometimes:** in testing it occasionally skipped an item or gave a vague answer to other questions. The app says "SI can make mistakes".
- **"At my school"**: the script names Canvas and Skyward. Check this matches your school.
- **Link:** the closing card shows canyons-connect-dbd53c.web.app. Tell me if you'd rather show a different link (for example the GitHub repo).

## Rebuilding

Everything is in `si-video/`: `script-source.json` (the lines), `visuals.json` (which visual goes with each line), `compose.html` (all scenes), `demo/` (the real screen recording and its time marks), `assets/` (footage, music, Pew screenshot), `audio/` (guide voice).
Steps: `.venv/bin/python scripts/tts.py` → `python3 scripts/build_timeline.py` → `node scripts/serve.mjs 8766 &` → `node scripts/render.mjs stills` (check `stills/contact-sheet.png`) → `node scripts/render.mjs video` → `bash scripts/mix.sh` → `python3 scripts/check.py` → `python3 scripts/gen_summary.py`.
To re-record the demo: serve the sample-data build (`app-src/build/web-mock`) on port 8765 and run `node scripts/record-demo.mjs`.
""")
open(os.path.join(ROOT, "output", "summary.md"), "w").write("\n".join(out))
print("output/summary.md")
