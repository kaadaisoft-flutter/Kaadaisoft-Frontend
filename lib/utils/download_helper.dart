import 'dart:typed_data';
import 'download_helper_stub.dart'
    if (dart.library.html) 'download_helper_web.dart' as helper;

void downloadBytes(Uint8List bytes, String filename) {
  helper.downloadBytes(bytes, filename);
}

void downloadFileBytes(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/octet-stream',
}) {
  helper.downloadFileBytes(bytes, filename, mimeType: mimeType);
}

void downloadUrl(String url, String filename) {
  helper.downloadUrl(url, filename);
}

void openFileBytesInNewTab(
  Uint8List bytes, {
  String mimeType = 'application/octet-stream',
}) {
  helper.openFileBytesInNewTab(bytes, mimeType: mimeType);
}
