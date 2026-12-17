import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Small JSON files in the app's own folder. Everything the app remembers is
/// stored here, and nothing leaves the device.
class JsonStore {
  JsonStore(this.folder);

  final Directory folder;

  static Future<JsonStore> open() async {
    final base = await getApplicationSupportDirectory();
    final folder = Directory(p.join(base.path, 'fajer'));
    await folder.create(recursive: true);
    return JsonStore(folder);
  }

  Future<dynamic> read(String name) async {
    final file = File(p.join(folder.path, '$name.json'));
    if (!await file.exists()) return null;
    try {
      return jsonDecode(await file.readAsString());
    } on FormatException {
      // Keep the damaged file for recovery and start again from defaults.
      await file.rename('${file.path}.damaged');
      return null;
    }
  }

  Future<void> pending = Future.value();

  /// Writes to a temporary file first, so a crash never leaves half a file.
  Future<void> write(String name, Object value) {
    final text = jsonEncode(value);
    final job = pending.then((_) async {
      final target = p.join(folder.path, '$name.json');
      final temporary = File('$target.tmp');
      await temporary.writeAsString(text, flush: true);
      await temporary.rename(target);
    });
    // One failed write must not block the ones after it.
    pending = job.catchError((_) {});
    return job;
  }
}
