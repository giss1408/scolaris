import 'dart:typed_data';

const _png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// The picked picture's type, read from its first bytes: in a browser the file's "path" has no extension. Anything that is not a PNG is
/// announced as JPEG; the server checks the content itself and refuses other formats with its own message.
String imageContentType(Uint8List bytes) {
  if (bytes.length >= _png.length && Iterable<int>.generate(_png.length).every((i) => bytes[i] == _png[i])) return 'image/png';
  return 'image/jpeg';
}
