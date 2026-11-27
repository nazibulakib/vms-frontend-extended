import 'dart:typed_data';

export 'web_file_helper_stub.dart'
    if (dart.library.js_interop) 'web_file_helper_web.dart';

class PickedDocumentFile {
  const PickedDocumentFile({
    required this.filename,
    required this.bytes,
    required this.contentType,
  });

  final String filename;
  final Uint8List bytes;
  final String contentType;
}
