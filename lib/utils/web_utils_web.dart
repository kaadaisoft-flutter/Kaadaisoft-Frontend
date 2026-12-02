// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'package:flutter/foundation.dart';

void notifyFirstFrame() {
  try {
    html.window.dispatchEvent(html.CustomEvent('flutter-first-frame'));
  } catch (_) {}
}

VoidCallback registerWebWakeListener(VoidCallback onWake) {
  StreamSubscription<html.Event>? visSub;
  StreamSubscription<html.Event>? focusSub;

  try {
    visSub = html.document.onVisibilityChange.listen((_) {
      if (html.document.visibilityState == 'visible') {
        onWake();
      }
    });
    focusSub = html.window.onFocus.listen((_) {
      onWake();
    });
  } catch (_) {}

  return () {
    visSub?.cancel();
    focusSub?.cancel();
  };
}
