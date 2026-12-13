import 'dart:async';
import 'dart:js_interop';

import 'si_engine.dart';

@JS('canyonsSI')
external _CanyonsSI? get _bridge;

extension type _CanyonsSI._(JSObject _) implements JSObject {
  external bool supported();
  external bool isLoaded();
  external JSPromise<JSAny?> load(JSFunction? onProgress);
  external JSPromise<JSString> ask(JSString system, JSString user, JSFunction onToken);
}

/// Web: bridges to `window.canyonsSI` from `web/si/si_helper.js`.
class SiEngine {
  const SiEngine();

  bool get isSupported => _bridge?.supported() ?? false;
  bool get isLoaded => _bridge?.isLoaded() ?? false;
  String get modelName => 'Qwen2.5 1.5B Instruct';

  Future<void> load(void Function(SiLoadProgress) onProgress) async {
    final b = _bridge;
    if (b == null) throw StateError('Study helper script did not load.');
    void cb(JSNumber fraction, JSString text) =>
        onProgress(SiLoadProgress(fraction.toDartDouble, text.toDart));
    await b.load(cb.toJS).toDart;
  }

  Stream<String> ask(String system, String user) {
    final b = _bridge;
    if (b == null) return Stream.error(StateError('Study helper script did not load.'));
    final controller = StreamController<String>();
    void onToken(JSString piece) {
      if (!controller.isClosed) controller.add(piece.toDart);
    }

    b.ask(system.toJS, user.toJS, onToken.toJS).toDart.then(
      (_) => controller.close(),
      onError: (Object e) {
        controller.addError(e);
        controller.close();
      },
    );
    return controller.stream;
  }
}
