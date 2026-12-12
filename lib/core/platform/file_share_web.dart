import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'file_share.dart';

Future<FileShareResult> shareOrDownload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  String? title,
  String? text,
}) async {
  final file = web.File(
    [bytes.toJS].toJS,
    fileName,
    web.FilePropertyBag(type: mimeType),
  );

  final data = web.ShareData(files: [file].toJS);
  if (title != null) data.title = title;
  if (text != null) data.text = text;

  bool canShare;
  try {
    canShare = web.window.navigator.canShare(data);
  } catch (_) {
    canShare = false; // canShare is missing in some browsers.
  }

  if (canShare) {
    try {
      await web.window.navigator.share(data).toDart;
      return FileShareResult.shared;
    } catch (e) {
      // AbortError: the user closed the sheet. Anything else: fall back.
      if (e.toString().contains('AbortError')) return FileShareResult.cancelled;
    }
  }

  _download(file, fileName);
  return FileShareResult.downloaded;
}

void _download(web.File file, String fileName) {
  final url = web.URL.createObjectURL(file);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.append(a);
  a.click();
  a.remove();
  Future.delayed(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
}
