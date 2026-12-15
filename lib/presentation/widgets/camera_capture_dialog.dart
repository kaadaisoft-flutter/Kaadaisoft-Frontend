import 'package:flutter/material.dart';
import 'package:cross_file/cross_file.dart';
import '../../utils/web_camera.dart';

class CameraCaptureDialog extends StatefulWidget {
  final String title;

  const CameraCaptureDialog({
    super.key,
    this.title = 'Take Photo',
  });

  static Future<XFile?> show(BuildContext context, {String title = 'Take Photo'}) {
    return showDialog<XFile?>(
      context: context,
      barrierDismissible: true,
      builder: (context) => CameraCaptureDialog(title: title),
    ).whenComplete(() {
      WebCameraController.stopAllActiveCameras();
    });
  }

  @override
  State<CameraCaptureDialog> createState() => _CameraCaptureDialogState();
}

class _CameraCaptureDialogState extends State<CameraCaptureDialog> {
  final WebCameraController _cameraController = WebCameraController();
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _cameraController.initialize(
      frontCamera: true,
      onUpdate: () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    WebCameraController.stopAllActiveCameras();
    super.dispose();
  }

  Future<void> _switchCamera() async {
    await _cameraController.switchCamera(
      onUpdate: () {
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _handleCapture() async {
    if (_isCapturing || !_cameraController.isReady) return;
    setState(() => _isCapturing = true);
    try {
      final xFile = await _cameraController.capturePhoto();
      if (mounted && xFile != null) {
        _cameraController.dispose();
        WebCameraController.stopAllActiveCameras();
        Navigator.of(context).pop(xFile);
        return;
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTamil = Localizations.localeOf(context).languageCode == 'ta';
    final media = MediaQuery.of(context);
    final isCompact = media.size.width < 600;

    return PopScope(
      onPopInvokedWithResult: (_, __) {
        _cameraController.dispose();
        WebCameraController.stopAllActiveCameras();
      },
      child: Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? 16 : 32,
        vertical: isCompact ? 24 : 40,
      ),
      child: Container(
        width: isCompact ? media.size.width * 0.95 : 460,
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2C),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.white10)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC49A3C).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt, color: Color(0xFFC49A3C), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isTamil ? 'புகைப்படம் எடுக்க' : widget.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 22),
                    onPressed: () {
                      _cameraController.dispose();
                      WebCameraController.stopAllActiveCameras();
                      Navigator.of(context).pop(null);
                    },
                  ),
                ],
              ),
            ),

            // Camera preview
            ClipRRect(
              child: Container(
                height: 380,
                width: double.infinity,
                color: Colors.black,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_cameraController.errorMessage != null)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.videocam_off, color: Colors.amber, size: 48),
                              const SizedBox(height: 12),
                              Text(
                                isTamil
                                    ? 'கேமரா அணுகல் இல்லை'
                                    : 'Camera Unavailable',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isTamil
                                    ? 'தயவுசெய்து உலாவி அமைப்புகளில் கேமரா அனுமதியை இயக்கவும்.'
                                    : 'Please allow camera permission in your browser settings and ensure a camera is connected.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white54, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      Positioned.fill(
                        child: _cameraController.buildPreview(),
                      ),
                      if (!_cameraController.isReady)
                        const Center(
                          child: CircularProgressIndicator(color: Color(0xFFC49A3C)),
                        ),
                      // Oval portrait guide overlay
                      IgnorePointer(
                        child: Container(
                          width: 220,
                          height: 280,
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFC49A3C), width: 2),
                            borderRadius: BorderRadius.circular(140),
                          ),
                        ),
                      ),
                      // Switch camera button
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.cameraswitch, color: Colors.white, size: 22),
                            tooltip: isTamil ? 'கேமரா மாற்ற' : 'Switch Camera',
                            onPressed: _switchCamera,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Capture button footer
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Colors.white10)),
              ),
              child: Center(
                child: GestureDetector(
                  onTap: _cameraController.isReady ? _handleCapture : null,
                  child: Opacity(
                    opacity: _cameraController.isReady ? 1.0 : 0.5,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                        color: const Color(0xFFC49A3C),
                      ),
                      child: _isCapturing
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : const Icon(Icons.camera, color: Colors.white, size: 32),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
