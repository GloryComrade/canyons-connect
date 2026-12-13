"""Final checks: length, section times, word count, and no "AI" anywhere in text."""
import json, re, subprocess, sys, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
tl = json.load(open("timeline.json"))
ok = True
def say(good, msg):
    global ok
    ok &= good
    print(("PASS " if good else "FAIL ") + msg)
for f in ["output/Canyons_Connect_SI_Challenge_guide.mp4", "output/Canyons_Connect_SI_Challenge_no_narration.mp4"]:
    if os.path.exists(f):
        d = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f]))
        wh = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0", f]).decode().strip().strip(",")
        say(120 <= d <= 180 and wh == "1920,1080", f"{f}: {d:.1f}s, {wh}")
targets = {s["id"]: s["target"] for s in json.load(open("script-source.json"))["sections"]}
for s in tl["sections"]:
    lo, hi = targets[s["id"]]
    say(lo - 1.5 <= s["length"] <= hi + 3.5, f"{s['title']}: {s['length']:.1f}s (target {lo}-{hi})")
words = sum(len(l["text"].split()) for l in tl["lines"])
say(290 <= words <= 360, f"{words} words")
say(all(len(l["text"]) <= 110 for l in tl["lines"]), "every line is 110 characters or less (longest %d)" % max(len(l["text"]) for l in tl["lines"]))
ai = re.compile(r"(?<![A-Za-z])A\.?I(?![A-Za-z])|artificial intelligence", re.I)
texts = {"script": " ".join(l["text"] for l in tl["lines"]), "visuals.json": open("visuals.json").read(),
         "compose.html (visible text)": re.sub(r"<[^>]+>|\{[^}]*\}", " ", open("compose.html").read().split("<script>")[1])}
for k, v in texts.items():
    hits = [m.group(0) for m in ai.finditer(v)]
    say(not hits, f'no "AI" in {k}' + (f": {hits}" if hits else ""))
# subtitles: each subtitle spans exactly its voice clip
d = json.load(open("audio/durations.json"))
say(all(abs((l["end"] - l["start"]) - d[l["n"] - 1]["dur"]) < 0.01 for l in tl["lines"]), "each subtitle matches its voice clip's start and length")
gaps = [tl["shots"][i]["end"] - tl["shots"][i]["start"] for i in range(len(tl["shots"]))]
say(max(gaps) <= 11, f"picture changes at least every {max(gaps):.1f}s (demo answer streams live)")
sys.exit(0 if ok else 1)
