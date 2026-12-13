import 'si_engine.dart';

/// Non-web platforms: the on-device model only runs in the browser for now.
class SiEngine {
  const SiEngine();

  bool get isSupported => false;
  bool get isLoaded => false;
  String get modelName => 'Qwen2.5 1.5B Instruct';

  Future<void> load(void Function(SiLoadProgress) onProgress) async {
    throw UnsupportedError('The study helper runs in the web app.');
  }

  Stream<String> ask(String system, String user) =>
      Stream.error(UnsupportedError('The study helper runs in the web app.'));
}
