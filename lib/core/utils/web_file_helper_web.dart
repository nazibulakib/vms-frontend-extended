import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:vms_frontend/core/utils/web_file_helper.dart';
import 'package:web/web.dart' as web;

Future<PickedDocumentFile?> pickDocumentFile() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.pdf,.png,.jpg,.jpeg,.webp';

  final completer = Completer<PickedDocumentFile?>();

  void handleChange(web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }
    final reader = web.FileReader();
    reader.onload = (web.Event _) {
      final result = reader.result;
      if (result == null) {
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      final buffer = (result as JSArrayBuffer).toDart;
      final bytes = buffer.asUint8List();
      if (!completer.isCompleted) {
        completer.complete(
          PickedDocumentFile(
            filename: file.name,
            bytes: bytes,
            contentType: file.type.isNotEmpty
                ? file.type
                : 'application/octet-stream',
          ),
        );
      }
    }.toJS;
    reader.onerror = (web.Event _) {
      if (!completer.isCompleted) completer.complete(null);
    }.toJS;
    reader.readAsArrayBuffer(file);
  }

  input.onchange = handleChange.toJS;
  input.oncancel = (web.Event _) {
    if (!completer.isCompleted) completer.complete(null);
  }.toJS;
  input.click();

  return completer.future;
}

void triggerBytesDownload(
  Uint8List bytes,
  String filename,
  String contentType,
) {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: contentType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  Future<void>.delayed(const Duration(seconds: 5), () {
    web.URL.revokeObjectURL(url);
  });
}

void openBytesInNewTab(Uint8List bytes, String contentType) {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: contentType),
  );
  final url = web.URL.createObjectURL(blob);
  web.window.open(url, '_blank');
  Future<void>.delayed(const Duration(minutes: 2), () {
    web.URL.revokeObjectURL(url);
  });
}
