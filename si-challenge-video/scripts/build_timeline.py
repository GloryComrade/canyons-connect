"""Build timeline.json (lines, sections, shots) and the script files.

Inputs: script-source.json, audio/durations.json, demo/marks.json, visuals.json
Outputs: timeline.json, output/script.json, output/script.srt, output/script.txt
"""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
J = lambda p: json.load(open(os.path.join(ROOT, p)))
src, durs, marks, visuals = J("script-source.json"), J("audio/durations.json"), J("demo/marks.json"), J("visuals.json")

LEAD = 0.5          # silence before the first line
GAP = 0.3           # between lines
SECTION_GAP = 0.45  # extra between sections
END_HOLD = 1.6      # closing card after the last line
DEMO_MIN = 50.5     # Product Demo section length

lines, sections = [], []
t = LEAD
n = 0
for si, s in enumerate(src["sections"]):
    if si:
        t += SECTION_GAP
    s_start = t if si else 0.0
    sec_lines = []
    for l in s["lines"]:
        n += 1
        d = durs[n - 1]["dur"]
        assert durs[n - 1]["text"] == l["text"], f"audio out of date for line {n}"
        sec_lines.append({"n": n, "section": s["id"], "section_title": s["title"], "text": l["text"],
                          "visual": l["visual"], "dur": d})
    if s["id"] == "demo":
        speech = sum(x["dur"] for x in sec_lines) + GAP * (len(sec_lines) - 1)
        extra = max(0.0, DEMO_MIN - speech)
        # give the extra time to the moments where the screen is doing something
        weights = {"demo-ask": 2, "demo-thinking": 1, "demo-answer": 3, "demo-data": 2, "demo-plan": 1, "demo-home": 1}
        wsum = sum(weights.get(x["visual"], 0) for x in sec_lines)
        for x in sec_lines:
            x["pad"] = extra * weights.get(x["visual"], 0) / wsum
    for i, x in enumerate(sec_lines):
        x["start"] = round(t, 3)
        x["end"] = round(t + x["dur"], 3)
        t = x["end"] + x.get("pad", 0) + (GAP if i < len(sec_lines) - 1 else 0)
        lines.append(x)
    sections.append({"id": s["id"], "title": s["title"], "start": round(s_start, 3)})
total = round(lines[-1]["end"] + END_HOLD, 3)
for i, s in enumerate(sections):
    s["end"] = sections[i + 1]["start"] if i + 1 < len(sections) else total
    s["length"] = round(s["end"] - s["start"], 2)

# Shots: one per line, from its start (first shot from 0) to the next line's start.
# Repeated visuals get step 1, 2, ...
shots = []
for i, l in enumerate(lines):
    start = 0.0 if i == 0 else round(l["start"] - 0.15, 3)
    end = total if i == len(lines) - 1 else round(lines[i + 1]["start"] - 0.15, 3)
    step = 1 + sum(1 for s in shots if s["visual"] == l["visual"])
    v = dict(visuals.get(l["visual"], {}))
    shot = {"visual": l["visual"], "start": start, "end": end, "step": step, "line": l["n"], **v}
    if "mark" in v:  # demo clip in-point
        inp = marks[v["mark"]] + v.get("offset", 0)
        if "end_at" in v:  # land the end of the shot on a later mark
            inp = max(inp, marks[v["end_at"]] + v.get("end_offset", 0) - (end - start))
        shot["in"] = round(inp, 3)
    shots.append(shot)
# Split any shot longer than 7 s in two. The second half is either another
# visual ("half2" in visuals.json) or the same scene continuing (no fade).
out = []
for s in shots:
    if s["end"] - s["start"] > 7.2 and not s.get("no_split"):
        mid = round((s["start"] + s["end"]) / 2, 3)
        a = dict(s); a["end"] = mid; a["half"] = 1
        if s.get("half2"):
            v2 = visuals[s["half2"]]
            b = {"visual": s["half2"], "start": mid, "end": s["end"], "step": 1, "line": s["line"], **v2}
            if "mark" in v2:
                b["in"] = round(marks[v2["mark"]] + v2.get("offset", 0), 3)
        else:
            b = dict(s); b["start"] = mid; b["half"] = 2; b["chain"] = True
            b["anim_offset"] = round(mid - s["start"], 3)
            if "in" in s:
                b["in"] = round(s["in"] + (mid - s["start"]), 3)
        out += [a, b]
    else:
        out.append(s)
shots = out

tl = {"fps": 30, "duration": total, "sections": sections, "lines": lines, "shots": shots}
json.dump(tl, open(os.path.join(ROOT, "timeline.json"), "w"), indent=1)

os.makedirs(os.path.join(ROOT, "output"), exist_ok=True)
json.dump({"project": src["project"], "duration": total, "words": sum(len(l["text"].split()) for l in lines),
           "sections": [{k: s[k] for k in ("id", "title", "start", "end")} for s in sections],
           "lines": [{"n": l["n"], "section": l["section_title"], "text": l["text"], "visual": l["visual"],
                      "start": l["start"], "end": l["end"]} for l in lines]},
          open(os.path.join(ROOT, "output", "script.json"), "w"), indent=1)

def ts(x, sep=","):
    h, r = divmod(x, 3600); m, s = divmod(r, 60)
    return f"{int(h):02d}:{int(m):02d}:{int(s):02d}{sep}{int(round((s % 1) * 1000)) % 1000:03d}"

with open(os.path.join(ROOT, "output", "script.srt"), "w") as f:
    for l in lines:
        f.write(f"{l['n']}\n{ts(l['start'])} --> {ts(l['end'])}\n{l['text']}\n\n")

def mmss(x):
    return f"{int(x // 60)}:{x % 60:04.1f}"

with open(os.path.join(ROOT, "output", "script.txt"), "w") as f:
    f.write(f"{src['project']}: SI Challenge script\n{len(lines)} lines, "
            f"{sum(len(l['text'].split()) for l in lines)} words, {mmss(total)} total\n")
    for s in sections:
        f.write(f"\n{s['title'].upper()}  ({mmss(s['start'])} to {mmss(s['end'])}, {s['length']:.0f} s)\n")
        for l in lines:
            if l["section"] == s["id"]:
                f.write(f"  [{mmss(l['start'])}] {l['text']}\n")

print(f"duration {total:.1f}s  shots {len(shots)}")
for s in sections:
    print(f"  {s['title']:<20} {s['length']:5.1f}s")
longest = max(shots, key=lambda s: s["end"] - s["start"])
print("longest shot", longest["visual"], round(longest["end"] - longest["start"], 2))
