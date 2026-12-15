import 'package:flutter/widgets.dart';
import 'package:cross_file/cross_file.dart';

class WebCameraController {
  bool isReady = false;
  bool isFrontCamera = true;
  String? errorMessage;

  Future<void> initialize({bool frontCamera = true, required VoidCallback onUpdate}) async {}

  Future<void> switchCamera({required VoidCallback onUpdate}) async {}

  Future<XFile?> capturePhoto() async => null;

  Widget buildPreview() => const SizedBox.shrink();

  static void stopAllActiveCameras() {}

  void dispose() {}
}
