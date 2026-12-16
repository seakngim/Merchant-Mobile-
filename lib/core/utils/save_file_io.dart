import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Android / iOS: writes the file to the app's Downloads folder (Android) or
/// Documents folder (iOS, visible in the Files app), then opens the share
/// sheet so the user can open it in a PDF viewer, save it or send it.
/// Desktop: ~/Downloads (temp folder if there is none).
Future<String> saveFile(String name, Uint8List bytes, String mime) async {
  final Directory dir;
  if (Platform.isAndroid) {
    dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  } else if (Platform.isIOS) {
    dir = await getApplicationDocumentsDirectory();
  } else {
    final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    final downloads = home == null ? null : Directory('$home${Platform.pathSeparator}Downloads');
    dir = downloads != null && downloads.existsSync() ? downloads : Directory.systemTemp;
  }
  await dir.create(recursive: true);
  final f = File('${dir.path}${Platform.pathSeparator}$name');
  await f.writeAsBytes(bytes, flush: true);
  if (Platform.isAndroid || Platform.isIOS) {
    // Don't fail the download if the user just dismisses the sheet.
    try {
      await Share.shareXFiles([XFile(f.path, mimeType: mime, name: name)], subject: name);
    } catch (_) {}
  }
  return f.path;
}
