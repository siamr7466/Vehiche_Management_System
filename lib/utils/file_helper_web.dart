// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'picked_file_data.dart';

Future<PickedFileData?> pickDocumentFile() {
  final completer = Completer<PickedFileData?>();
  final input = html.FileUploadInputElement()
    ..accept = '.pdf,.png,.jpg,.jpeg,.webp,.doc,.docx,.txt';

  bool resolved = false;

  input.onChange.listen((_) {
    final files = input.files;
    if (files == null || files.isEmpty) {
      if (!resolved) {
        resolved = true;
        completer.complete(null);
      }
      return;
    }

    final file = files.first;
    final reader = html.FileReader();
    reader.onLoadEnd.listen((_) {
      if (resolved) return;
      resolved = true;
      final result = reader.result;
      if (result is Uint8List) {
        completer.complete(PickedFileData(
          name: file.name,
          contentType: file.type.isNotEmpty ? file.type : 'application/octet-stream',
          bytes: result,
        ));
      } else if (result is ByteBuffer) {
        completer.complete(PickedFileData(
          name: file.name,
          contentType: file.type.isNotEmpty ? file.type : 'application/octet-stream',
          bytes: result.asUint8List(),
        ));
      } else {
        completer.complete(null);
      }
    });
    reader.onError.listen((_) {
      if (!resolved) {
        resolved = true;
        completer.complete(null);
      }
    });
    reader.readAsArrayBuffer(file);
  });

  // Fallback resolve if user cancels dialog and window regains focus
  html.window.onFocus.first.then((_) {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!resolved && (input.files == null || input.files!.isEmpty)) {
        resolved = true;
        completer.complete(null);
      }
    });
  });

  input.click();
  return completer.future;
}

Future<void> downloadBytesFile(Uint8List bytes, String fileName, String contentType) async {
  final blob = html.Blob([bytes], contentType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
}
