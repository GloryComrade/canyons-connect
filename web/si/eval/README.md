# SI accuracy test

Runs the study helper's exact rules and model (same call as `web/si/si_helper.js`) on
5 made-up students × 5 questions and checks each answer automatically:
made-up grades, classes, dates or quoted assignments; most urgent work first; urgency
order kept; names the lowest-grade class; says it can't tell when data is missing;
points to a counselor for well-being questions; ≤4 steps.

- In a browser: serve `web/si` (e.g. `cd web/si && python3 -m http.server 8000`), open
  http://localhost:8000/eval/ in Chrome, pick a model, press **Run test**, then **Download results**.
- Automated (real Chrome, WebGPU): `cd web/si/eval && npm i playwright@1 --no-save && node run-on-mac.mjs`.
  Saves `results/<model>.json` and a screenshot. Default: Llama 3.2 3B × 3 repeats, then Qwen 2.5 1.5B × 2.
- Checker tests: `node test-checks.mjs`.

The checks are deliberately simple pattern matches, so read the "Every answer" list too:
a check can miss a made-up detail written in an unusual way.
