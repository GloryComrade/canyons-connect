// Canyons Connect SI study helper: runs a small open model fully in the
// browser with WebLLM (WebGPU). No server, no API key; the student's data
// never leaves the device. The 6 MB WebLLM bundle is only fetched when the
// student turns the helper on.
const DEFAULT_MODEL = "Llama-3.2-3B-Instruct-q4f16_1-MLC";
// For testing other models: add ?si_model=<WebLLM model id> to the URL.
const MODEL = new URLSearchParams(location.search).get("si_model") || DEFAULT_MODEL;

let engine = null;
let enginePromise = null;
let progressListener = null;

window.canyonsSI = {
  model: MODEL,

  supported() {
    return typeof navigator !== "undefined" && !!navigator.gpu;
  },

  isLoaded() {
    return engine !== null;
  },

  // Downloads (first time, then cached by the browser) and starts the model.
  // onProgress(fraction 0..1, text) is called while loading.
  load(onProgress) {
    if (onProgress) progressListener = onProgress;
    if (!enginePromise) {
      enginePromise = (async () => {
        // The model needs WebGPU with 16-bit floats; check before a 2 GB download.
        const adapter = await navigator.gpu?.requestAdapter();
        if (!adapter || !adapter.features.has("shader-f16")) throw new Error("si-unsupported");
        const webllm = await import("./web-llm.js");
        const e = await webllm.CreateMLCEngine(MODEL, {
          initProgressCallback: (r) => {
            if (progressListener) progressListener(r.progress ?? 0, r.text ?? "");
          },
        });
        engine = e;
        return true;
      })().catch((err) => {
        enginePromise = null;
        throw err;
      });
    }
    return enginePromise;
  },

  // Streams an answer. onToken(text) gets each new piece; resolves to the
  // whole answer.
  async ask(system, user, onToken) {
    await this.load(null);
    const chunks = await engine.chat.completions.create({
      messages: [
        { role: "system", content: system },
        { role: "user", content: user },
      ],
      stream: true,
      temperature: 0.2,
      max_tokens: 320,
    });
    let text = "";
    for await (const c of chunks) {
      const piece = c.choices?.[0]?.delta?.content || "";
      if (piece) {
        text += piece;
        if (onToken) onToken(piece);
      }
    }
    return text;
  },
};
