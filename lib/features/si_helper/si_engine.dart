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

/// Plain words for a failed start; the technical error never reaches students.
String siLoadErrorMessage(Object error) {
  final e = '$error'.toLowerCase();
  if (e.contains('si-unsupported')) {
    return "This computer's browser or graphics chip can't run the helper. "
        'Try Chrome or Edge on a newer laptop.';
  }
  if (e.contains('fetch') || e.contains('network') || e.contains('cache')) {
    return "The download didn't finish. Check your internet connection and try again. "
        'It picks up where it stopped.';
  }
  return "The helper couldn't start. Close other tabs and try again, or use Chrome or Edge on a newer laptop.";
}
