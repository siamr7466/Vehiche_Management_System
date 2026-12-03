import 'dart:typed_data';

class PickedFileData {
  final String name;
  final String contentType;
  final Uint8List bytes;

  const PickedFileData({
    required this.name,
    required this.contentType,
    required this.bytes,
  });
}
