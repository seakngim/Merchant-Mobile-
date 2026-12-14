import 'dart:typed_data';

import 'save_file_io.dart' if (dart.library.js_interop) 'save_file_web.dart' as impl;

/// Saves [bytes] as a file the user can open.
/// * Web: the browser downloads it (normal Downloads folder).
/// * Desktop: ~/Downloads (or the temp folder if there is none).
/// * Phone: the app's temp folder (a share sheet would need a plugin).
/// Returns where it went ("Downloads" or a path), or throws on failure.
Future<String> saveFile(String name, Uint8List bytes, {String mime = 'application/pdf'}) => impl.saveFile(name, bytes, mime);
