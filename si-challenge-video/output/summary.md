# Canyons Connect: SI Challenge video

**Length:** 2:51.9 · **Words:** 328 · **Lines:** 28 · 1920x1080, 30 fps

## Files in output/

- `Canyons_Connect_SI_Challenge_guide.mp4`: the video with the guide voice (edge-tts, en-US-AndrewMultilingualNeural, rate -24%).
- `Canyons_Connect_SI_Challenge_no_narration.mp4`: same video with subtitles and music, no voice.
- `script.json`, `script.srt`, `script.txt`: every line with its section, visual and start/end time.
- `prompter.html`: teleprompter for recording yourself (see below).

## Script

### The Problem (0:00.0 to 0:19.7, 20 s)

- `0:00.5` About seven in ten teens feel pressure to get good grades.
- `0:06.4` At my school, homework is in Canvas, grades in Skyward, and the rest is in other apps.
- `0:15.0` Each app shows one piece, so due dates slip by.

### Our Solution (0:19.7 to 0:35.0, 15 s)

- `0:19.7` So John Hogan and I built Canyons Connect, one app for a student's whole school life.
- `0:27.0` Its study helper uses superintelligence, or SI, to turn it all into a plan.

### Product Demo (0:35.0 to 1:26.0, 51 s)

- `0:35.0` Meet Maya. It's Tuesday night, and she opens Canyons Connect.
- `0:41.4` Her homework from Canvas and her grades from Skyward share one screen.
- `0:47.3` It also brings in my other apps: The Utah View for news,
- `0:52.9` Photo Drop for event photos, and my setlist tracker for her jazz band.
- `0:59.5` Then she asks the SI study helper, "What should I work on tonight?"
- `1:05.5` It reads only her own due dates and grades, right on her laptop.
- `1:11.3` In seconds, it puts tonight's lab report and the overdue problem set first.
- `1:19.5` And she can check exactly what it used.
- `1:23.3` Now Maya has a plan.

### How the SI Works (1:26.0 to 1:44.0, 18 s)

- `1:26.0` Here's the flow: the app turns your homework and grades into a short note.
- `1:33.0` The SI reads that note and writes back a plan.
- `1:37.4` It's Llama three point two, an open model, running in the browser.

### Building & Testing (1:44.0 to 2:04.6, 21 s)

- `1:44.0` We built it in Flutter, for the web, phones and laptops.
- `1:49.7` The hard part: a small model gave vague plans, so we switched to a stronger one.
- `1:56.9` Twenty students in my grade tested the app. Next, they'll try the SI helper.

### Responsible SI (2:04.6 to 2:16.5, 12 s)

- `2:04.6` Responsible SI matters: your data never leaves your device.
- `2:11.1` The helper shows what it read, and warns that it can make mistakes.

### Community Impact (2:16.5 to 2:39.4, 23 s)

- `2:16.5` Any student juggling these apps could use it.
- `2:20.4` Our goal is fewer missed assignments and less late-night stress.
- `2:26.5` We'll measure it by asking testers about missed due dates, before and after.
- `2:32.8` Since the SI runs on each device, it costs nothing extra to grow.

### Closing (2:39.4 to 2:51.9, 12 s)

- `2:39.4` Canyons Connect turns scattered apps into one clear plan.
- `2:45.5` That's SI helping students and keeping their data private.

## What each visual shows

- `0:00.0` **stat-pew**: Evidence card: "7 in 10" big number beside a screenshot of the Pew Research page, with the sentence highlighted ("Pew Research Center, 2025").
- `0:06.2` **scattered-apps**: Animated diagram: one student linked to three separate apps (Homework in Canvas, Grades in Skyward, Club news in group chats).
- `0:10.5` **footage-28321**: Mixkit footage: a frustrated student studying his notes at school.
- `0:14.8` **footage-39780**: Mixkit footage: a girl woken by messages arriving on her phone.
- `0:19.6` **title-solution**: Opening title card: Canyons Connect, tagline, "Created by Ryan Cheng & John Hogan · Grade 11".
- `0:26.9` **footage-50133**: Mixkit footage: a student studying at night.
- `0:30.9` **demo-glimpse**: First look at the real SI study helper answer (screen recording).
- `0:34.9` **demo-home**: Screen recording: Home on Tuesday evening (greeting, quick actions, study helper card). Label: Whole school day, one screen.
- `0:41.2` **demo-due**: Screen recording: Due soon list (overdue problem set, lab report due tonight). Label: Due soon, most urgent first.
- `0:47.1` **demo-utah**: 
- `0:52.7` **demo-photo**: 
- `0:59.3` **demo-ask**: Screen recording: typing "What should I work on tonight?". Label: Ask in plain words.
- `1:05.3` **demo-thinking**: Screen recording: the SI starts answering on the laptop. Label: SI runs on this laptop.
- `1:11.1` **demo-answer**: Screen recording: the real answer streams in (lab report first, then the overdue problem set). Label: A plan in seconds.
- `1:19.3` **demo-data**: Screen recording: "What the helper sees" opened, showing the exact note the SI read. Label: See exactly what SI used.
- `1:23.1` **demo-plan**: Screen recording: the finished plan. Label: Ready to start tonight.
- `1:25.8` **flow**: Animated flow diagram: Your homework & grades → A short note → SI on your laptop → Your plan.
- `1:37.2` **stack**: Technology stack: Canyons Connect (Flutter web) / WebLLM / WebGPU / Llama 3.2 3B, with No server, No API key.
- `1:43.9` **timeline**: Timeline: App built in Flutter → SI helper added → Small model gave vague plans (Qwen 2.5 1.5B) → Switched to Llama 3.2 3B → 21 automated tests pass.
- `1:56.8` **stat-testers**: Big number card: 20 students in my grade tested the app (before the SI helper), with "Next: they test the SI study helper".
- `2:04.5` **cards**: Responsible SI cards: Privacy, Accuracy, Transparency, Safety.
- `2:16.4` **footage-28325**: Mixkit footage: two students studying together in a school corridor.
- `2:20.3` **impact-goals**: Goal cards marked "Not measured yet": Fewer missed assignments, Less late-night stress.
- `2:26.3` **impact-measure**: Planned before/after survey of the testers about missed due dates (marked "Planned").
- `2:32.7` **compare**: Comparison: SI on a server vs SI on the student's device (where data goes, cost per student).
- `2:39.3` **closing**: Closing card: Canyons Connect, "Scattered apps → one clear plan", then the link canyons-connect-dbd53c.web.app.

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
