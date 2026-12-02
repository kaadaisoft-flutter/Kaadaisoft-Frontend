import 'package:flutter/foundation.dart';
import 'web_utils_stub.dart' if (dart.library.html) 'web_utils_web.dart' as impl;

void notifyFirstFrame() {
  impl.notifyFirstFrame();
}

/// Registers browser tab visibility / window focus listeners on Web.
/// Returns a dispose callback to remove listeners.
VoidCallback registerWebWakeListener(VoidCallback onWake) {
  return impl.registerWebWakeListener(onWake);
}
