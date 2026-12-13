/// On-device SI engine used by the study helper.
///
/// On the web this talks to `web/si/si_helper.js`, which runs an open model
/// (Llama 3.2 3B Instruct) in the browser with WebLLM and WebGPU. Nothing is
/// sent to a server. Other platforms get a stub that reports "not supported".
library;

export 'si_engine_stub.dart' if (dart.library.js_interop) 'si_engine_web.dart';

/// Loading progress for the one-time model download / start-up.
class SiLoadProgress {
  const SiLoadProgress(this.fraction, this.text);
  final double fraction;
  final String text;
}
