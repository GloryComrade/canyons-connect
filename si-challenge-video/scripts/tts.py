"""Guide voice: one mp3 per line with edge-tts, then measure durations.
Usage: .venv/bin/python scripts/tts.py   (writes audio/lineNN.mp3 + audio/durations.json)
"""
import asyncio, json, os, subprocess, hashlib

import edge_tts

VOICE = "en-US-AndrewMultilingualNeural"
RATE = "-24%"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = json.load(open(os.path.join(ROOT, "script-source.json")))
os.makedirs(os.path.join(ROOT, "audio"), exist_ok=True)


def dur(p):
    out = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                   "-of", "csv=p=0", p])
    return float(out)


async def main():
    lines = [l for s in src["sections"] for l in s["lines"]]
    result = []
    for i, l in enumerate(lines, 1):
        p = os.path.join(ROOT, "audio", f"line{i:02d}.mp3")
        key = hashlib.md5((VOICE + RATE + l["text"]).encode()).hexdigest()
        kp = p + ".key"
        if not (os.path.exists(p) and os.path.exists(kp) and open(kp).read() == key):
            for attempt in range(6):
                try:
                    await edge_tts.Communicate(l["text"], VOICE, rate=RATE).save(p)
                    break
                except Exception as e:
                    print("retry", i, type(e).__name__)
                    await asyncio.sleep(2 + attempt * 2)
            else:
                raise SystemExit(f"edge-tts failed on line {i}")
            open(kp, "w").write(key)
        result.append({"n": i, "text": l["text"], "dur": round(dur(p), 3)})
    json.dump(result, open(os.path.join(ROOT, "audio", "durations.json"), "w"), indent=1)
    total = sum(r["dur"] for r in result)
    words = sum(len(r["text"].split()) for r in result)
    print(f"lines={len(result)} words={words} speech={total:.1f}s wpm={words / total * 60:.0f}")
    i = 0
    for s in src["sections"]:
        d = sum(r["dur"] for r in result[i:i + len(s["lines"])])
        w = sum(len(r["text"].split()) for r in result[i:i + len(s["lines"])])
        print(f"  {s['title']:<20} {d:5.1f}s  {w} words  target {s['target']}")
        i += len(s["lines"])

asyncio.run(main())
