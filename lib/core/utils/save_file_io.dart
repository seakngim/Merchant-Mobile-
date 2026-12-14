import 'dart:io';
import 'dart:typed_data';

Future<String> saveFile(String name, Uint8List bytes, String mime) async {
  final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  var dir = home == null ? null : Directory('$home${Platform.pathSeparator}Downloads');
  if (dir == null || !dir.existsSync() || Platform.isAndroid || Platform.isIOS) dir = Directory.systemTemp;
  final f = File('${dir.path}${Platform.pathSeparator}$name');
  await f.writeAsBytes(bytes, flush: true);
  return f.path;
}
