# SI study helper

An on-device helper that answers questions like "What should I work on tonight?"
from the student's own assignments, grades and upcoming events.

- **Model:** Llama 3.2 3B Instruct (q4f16), run in the browser by
  [WebLLM](https://github.com/mlc-ai/web-llm) 0.2.89 on WebGPU. No server, no
  API key, and the student's data never leaves the device.
- **Where:** Home → "Ask the study helper", route `/si-helper`.
- **Files:** `web/si/si_helper.js` (bridge, loads the vendored
  `web/si/web-llm.js` only when the helper is turned on),
  `lib/features/si_helper/` (Dart UI, engine bridge, context builder).
- **First start:** downloads about 2 GB of model weights from Hugging Face,
  cached by the browser afterwards (a few seconds to start). Needs a browser
  with WebGPU (Chrome or Edge on a computer). Phones and the native apps show
  an "open this on a computer" message.
- **Grounding:** `SiContext.build` turns open assignments (sorted by urgency,
  with plain labels like "OVERDUE" and "due TONIGHT"), grades and this week's
  events into a short note. The system prompt tells the model to use only that
  note. The same note is shown under "What the helper sees".
- **Try another model:** add `?si_model=<WebLLM model id>` before the `#`,
  e.g. `/?si_model=Qwen2.5-1.5B-Instruct-q4f16_1-MLC#/si-helper`.
  Qwen2.5 1.5B was tried first: fast, but its plans were vague and it invented
  a grade, so the default is the 3B Llama.
- **Wording:** the UI says SI (superintelligence), never AI, for the
  Presidential SI Challenge.
- Llama 3.2 is under the Llama 3.2 Community License ("Built with Llama").
