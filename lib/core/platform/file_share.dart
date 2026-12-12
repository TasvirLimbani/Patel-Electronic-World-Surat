import 'dart:typed_data';

import 'file_share_stub.dart' if (dart.library.js_interop) 'file_share_web.dart' as impl;

enum FileShareResult {
  /// The system share sheet was shown and the user picked an app.
  shared,

  /// The user closed the share sheet.
  cancelled,

  /// Sharing files is not supported here; the file was downloaded instead.
  downloaded,

  /// Neither sharing nor downloading is possible on this platform.
  unsupported,
}

/// Opens the system share sheet with [bytes] as a file (phones), or downloads
/// it when the browser cannot share files (most desktops).
///
/// Must be called straight from a tap: browsers only allow sharing during a
/// user gesture.
Future<FileShareResult> shareOrDownloadFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  String? title,
  String? text,
}) =>
    impl.shareOrDownload(bytes: bytes, fileName: fileName, mimeType: mimeType, title: title, text: text);
