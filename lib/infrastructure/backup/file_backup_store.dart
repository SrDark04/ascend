import 'dart:io';

import 'package:ascend/application/ports/backup_ports.dart';
import 'package:path_provider/path_provider.dart';

/// Escribe el respaldo en la carpeta temporal de la app (`cache/backups`)
/// y borra los anteriores: contienen datos sin cifrar.
class FileBackupStore implements BackupStore {
  const new({Future<Directory> Function()? baseDirectory})
    : _baseDirectory = baseDirectory ?? getTemporaryDirectory;

  final Future<Directory> Function() _baseDirectory;

  @override
  Future<String> write(String fileName, List<int> bytes) async {
    final dir = Directory('${(await _baseDirectory()).path}/backups');
    if (dir.existsSync()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
