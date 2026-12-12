import 'dart:typed_data';

import 'file_share.dart';

Future<FileShareResult> shareOrDownload({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  String? title,
  String? text,
}) async =>
    FileShareResult.unsupported;
