import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

void _triggerAnchorDownload(String href, String filename, {bool revokeAfter = false}) {
  final anchor = html.AnchorElement(href: href)
    ..setAttribute('download', filename)
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  if (revokeAfter) {
    Future.delayed(const Duration(seconds: 5), () => html.Url.revokeObjectUrl(href));
  }
}

void downloadBytes(Uint8List bytes, String filename) {
  final blob = html.Blob([bytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  final url = html.Url.createObjectUrlFromBlob(blob);
  _triggerAnchorDownload(url, filename, revokeAfter: true);
}

void downloadFileBytes(
  Uint8List bytes,
  String filename, {
  String mimeType = 'application/octet-stream',
}) {
  final blob = html.Blob([bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  _triggerAnchorDownload(url, filename, revokeAfter: true);
}

void downloadUrl(String url, String filename) {
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..setAttribute('target', '_blank')
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
}

void openFileBytesInNewTab(
  Uint8List bytes, {
  String mimeType = 'application/octet-stream',
}) {
  final blob = html.Blob([bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.window.open(url, '_blank');
  Future.delayed(const Duration(seconds: 10), () => html.Url.revokeObjectUrl(url));
}
