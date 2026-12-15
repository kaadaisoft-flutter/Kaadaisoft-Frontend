// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';
import 'package:cross_file/cross_file.dart';

class WebCameraController {
  static int _viewCounter = 0;
  static final Set<html.MediaStream> _activeStreams = <html.MediaStream>{};
  static final Set<html.VideoElement> _activeVideos = <html.VideoElement>{};

  html.VideoElement? _videoElement;
  html.MediaStream? _stream;
  late final String _viewType;
  bool _isDisposed = false;
  int _initToken = 0;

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
    _activeVideos.add(_videoElement!);

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _videoElement!,
    );
  }

  Future<void> initialize({bool frontCamera = true, required VoidCallback onUpdate}) async {
    final int token = ++_initToken;
    isFrontCamera = frontCamera;
    isReady = false;
    errorMessage = null;
    if (!_isDisposed) onUpdate();

    _stopStream();

    final mediaDevices = html.window.navigator.mediaDevices;
    if (mediaDevices == null) {
      errorMessage = 'Camera API not supported in this browser.';
      if (!_isDisposed) onUpdate();
      return;
    }

    try {
      html.MediaStream acquiredStream;
      try {
        acquiredStream = await mediaDevices.getUserMedia({
          'video': {
            'facingMode': frontCamera ? 'user' : 'environment',
            'width': {'ideal': 1280},
            'height': {'ideal': 960},
          },
          'audio': false,
        });
      } catch (_) {
        // Fallback for desktop webcams that do not accept facingMode constraints
        acquiredStream = await mediaDevices.getUserMedia({
          'video': true,
          'audio': false,
        });
      }

      _activeStreams.add(acquiredStream);
      if (_isDisposed || token != _initToken) {
        _stopSpecificStream(acquiredStream);
        return;
      }

      _stream = acquiredStream;
      if (_videoElement != null && _stream != null) {
        _videoElement!.style.transform = isFrontCamera ? 'scaleX(-1)' : 'none';
        _videoElement!.srcObject = _stream;
        await _videoElement!.play();
        if (_isDisposed || token != _initToken) {
          _stopStream();
          return;
        }
        isReady = true;
      }
    } catch (e) {
      errorMessage = e.toString();
    }
    if (!_isDisposed && token == _initToken) {
      onUpdate();
    }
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

  static void _stopSpecificStream(html.MediaStream? stream) {
    if (stream == null) return;
    try {
      for (final track in stream.getTracks().toList()) {
        track.enabled = false;
        track.stop();
        try {
          stream.removeTrack(track);
        } catch (_) {}
      }
    } catch (_) {}
    _activeStreams.remove(stream);
  }

  static void _detachVideoElement(html.VideoElement? video) {
    if (video == null) return;
    try {
      final srcObj = video.srcObject;
      if (srcObj is html.MediaStream) {
        _stopSpecificStream(srcObj);
      }
      video.pause();
      video.srcObject = null;
      video.removeAttribute('src');
      video.load();
      video.remove();
    } catch (_) {}
    _activeVideos.remove(video);
  }

  static void stopAllActiveCameras() {
    for (final stream in _activeStreams.toList()) {
      _stopSpecificStream(stream);
    }
    _activeStreams.clear();
    for (final video in _activeVideos.toList()) {
      _detachVideoElement(video);
    }
    _activeVideos.clear();
    try {
      final videos = html.document.querySelectorAll('video');
      for (final node in videos) {
        if (node is html.VideoElement) {
          _detachVideoElement(node);
        }
      }
    } catch (_) {}
  }

  void _stopStream() {
    isReady = false;
    try {
      _stopSpecificStream(_stream);
      _stream = null;
      if (_videoElement != null) {
        _videoElement!.pause();
        _videoElement!.srcObject = null;
        _videoElement!.removeAttribute('src');
        _videoElement!.load();
      }
    } catch (_) {}
  }

  void dispose() {
    _isDisposed = true;
    _initToken++;
    _stopStream();
    _detachVideoElement(_videoElement);
    _videoElement = null;
  }
}
