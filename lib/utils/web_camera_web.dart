// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';
import 'package:cross_file/cross_file.dart';

class WebCameraController {
  static int _viewCounter = 0;

  html.VideoElement? _videoElement;
  html.MediaStream? _stream;
  late final String _viewType;

  bool isReady = false;
  bool isFrontCamera = true;
  String? errorMessage;

  WebCameraController() {
    _viewCounter++;
    _viewType = 'kaadaisoft-webcam-${DateTime.now().microsecondsSinceEpoch}-$_viewCounter';
    _videoElement = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _videoElement!,
    );
  }

  Future<void> initialize({bool frontCamera = true, required VoidCallback onUpdate}) async {
    isFrontCamera = frontCamera;
    isReady = false;
    errorMessage = null;
    onUpdate();

    _stopStream();

    final mediaDevices = html.window.navigator.mediaDevices;
    if (mediaDevices == null) {
      errorMessage = 'Camera API not supported in this browser.';
      onUpdate();
      return;
    }

    try {
      try {
        _stream = await mediaDevices.getUserMedia({
          'video': {
            'facingMode': frontCamera ? 'user' : 'environment',
            'width': {'ideal': 1280},
            'height': {'ideal': 960},
          },
          'audio': false,
        });
      } catch (_) {
        // Fallback for desktop webcams that do not accept facingMode constraints
        _stream = await mediaDevices.getUserMedia({
          'video': true,
          'audio': false,
        });
      }

      if (_videoElement != null && _stream != null) {
        _videoElement!.style.transform = isFrontCamera ? 'scaleX(-1)' : 'none';
        _videoElement!.srcObject = _stream;
        await _videoElement!.play();
        isReady = true;
      }
    } catch (e) {
      errorMessage = e.toString();
    }
    onUpdate();
  }

  Future<void> switchCamera({required VoidCallback onUpdate}) async {
    await initialize(frontCamera: !isFrontCamera, onUpdate: onUpdate);
  }

  Future<XFile?> capturePhoto() async {
    if (_videoElement == null || !isReady) return null;
    final int w = (_videoElement!.videoWidth > 0) ? _videoElement!.videoWidth : 640;
    final int h = (_videoElement!.videoHeight > 0) ? _videoElement!.videoHeight : 480;

    final canvas = html.CanvasElement(width: w, height: h);
    final ctx = canvas.context2D;

    if (isFrontCamera) {
      ctx.translate(w, 0);
      ctx.scale(-1, 1);
    }
    ctx.drawImageScaled(_videoElement!, 0, 0, w, h);

    final dataUrl = canvas.toDataUrl('image/jpeg', 0.9);
    final parts = dataUrl.split(',');
    if (parts.length < 2) return null;

    final Uint8List bytes = base64Decode(parts[1]);
    final blob = html.Blob([bytes], 'image/jpeg');
    final blobUrl = html.Url.createObjectUrlFromBlob(blob);

    return XFile.fromData(
      bytes,
      name: 'camera_${DateTime.now().millisecondsSinceEpoch}.jpg',
      mimeType: 'image/jpeg',
      path: blobUrl,
    );
  }

  Widget buildPreview() {
    return HtmlElementView(viewType: _viewType);
  }

  void _stopStream() {
    try {
      _stream?.getTracks().forEach((track) => track.stop());
      _stream = null;
      if (_videoElement != null) {
        _videoElement!.srcObject = null;
      }
    } catch (_) {}
  }

  void dispose() {
    _stopStream();
  }
}
