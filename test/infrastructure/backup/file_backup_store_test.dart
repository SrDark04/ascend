import 'dart:io';

import 'package:ascend/infrastructure/backup/file_backup_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory base;
  late FileBackupStore store;

  setUp(() {
    base = Directory.systemTemp.createTempSync('ascend_backup_test_');
    store = FileBackupStore(baseDirectory: () async => base);
  });
  tearDown(() => base.deleteSync(recursive: true));

  test('escribe los bytes tal cual en cache/backups', () async {
    final path = await store.write('a.ascend', [1, 2, 3, 250]);
    expect(path, '${base.path}/backups/a.ascend');
    expect(File(path).readAsBytesSync(), [1, 2, 3, 250]);
  });

  test(
    'sustituye respaldos anteriores: no se acumulan datos sin cifrar',
    () async {
      await store.write('viejo.ascend', [1]);
      final path = await store.write('nuevo.ascend', [2]);
      final names = Directory('${base.path}/backups')
          .listSync()
          .map((e) => e.uri.pathSegments.last)
          .toList();
      expect(names, ['nuevo.ascend']);
      expect(File(path).existsSync(), isTrue);
    },
  );

  test('mismo nombre: sobrescribe', () async {
    await store.write('a.ascend', [1, 1, 1]);
    final path = await store.write('a.ascend', [9]);
    expect(File(path).readAsBytesSync(), [9]);
  });
}
