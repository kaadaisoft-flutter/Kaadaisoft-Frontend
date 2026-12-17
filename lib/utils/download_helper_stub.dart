import 'dart:typed_data';

void downloadBytes(Uint8List bytes, String filename) {
  // Do nothing or print error for non-web
  print('Download not supported on this platform');
}

void downloadFileBytes(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/octet-stream',
}) {
  print('Download not supported on this platform');
}

void downloadUrl(String url, String filename) {
  print('Download URL not supported on this platform');
}

void openFileBytesInNewTab(
  Uint8List bytes, {
  String mimeType = 'application/octet-stream',
}) {
  print('Open in new tab not supported on this platform');
}
