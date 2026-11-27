/// `createTokenStore()` for the platform the app runs on.
library;

export 'token_store_io.dart' if (dart.library.js_interop) 'token_store_web.dart';
