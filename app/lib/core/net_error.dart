/// Whether an error is a failed network socket. `dart:io` does not exist in a browser, where dio reports such failures as connection errors.
library;

export 'net_error_io.dart' if (dart.library.js_interop) 'net_error_web.dart';
