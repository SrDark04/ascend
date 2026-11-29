import 'dart:convert';
import 'dart:io';

import 'package:ascend/domain/backup/backup_file.dart';
import 'package:flutter_test/flutter_test.dart';

BackupFile sample() => BackupFile(
  createdAt: DateTime.utc(2026, 11, 28, 15, 30),
  appVersion: '0.2.0+2',
  schemaVersion: 5,
  preferences: const {'weight_unit': 'lb', 'theme_mode': 'dark'},
  tables: {
    'exercise': [
      {'id': 'e1', 'name': 'Press de banca', 'defaultRestS': 120},
    ],
    'workout_set': [
      {'id': 's1', 'weightKg': 62.5, 'reps': 8, 'rir': null},
      {'id': 's2', 'weightKg': 60.0, 'reps': 10, 'rir': 2.0},
    ],
    'muscle_group': const [],
  },
);

List<int> gz(Object json) => gzip.encode(utf8.encode(jsonEncode(json)));

Map<String, Object?> valid() => sample().toJson();

void main() {
  group('codificación', () {
    test('ida y vuelta conserva todo', () {
      final back = BackupFile.decode(sample().encode());
      expect(back.createdAt, DateTime.utc(2026, 11, 28, 15, 30));
      expect(back.appVersion, '0.2.0+2');
      expect(back.schemaVersion, 5);
      expect(back.formatVersion, backupFormatVersion);
      expect(back.preferences, {'weight_unit': 'lb', 'theme_mode': 'dark'});
      expect(back.tables.keys, ['exercise', 'workout_set', 'muscle_group']);
      expect(back.tables['workout_set']!.last, {
        'id': 's2',
        'weightKg': 60.0,
        'reps': 10,
        'rir': 2.0,
      });
      expect(back.tables['workout_set']!.first['rir'], isNull);
    });

    test('el archivo es gzip (empieza por 1f 8b) y más chico que el JSON', () {
      final bytes = sample().encode();
      expect(bytes.take(2), [0x1f, 0x8b]);
      final plain = utf8.encode(jsonEncode(sample().toJson()));
      expect(bytes.length, lessThan(plain.length));
    });

    test('conserva tildes y caracteres no ASCII', () {
      final b = BackupFile(
        createdAt: DateTime.utc(2026),
        appVersion: '1',
        schemaVersion: 5,
        tables: {
          'exercise': [
            {'name': 'Peso muerto rumano — ñandú «ü» 💪'},
          ],
        },
      );
      expect(
        BackupFile.decode(b.encode()).tables['exercise']!.single['name'],
        'Peso muerto rumano — ñandú «ü» 💪',
      );
    });

    test('cuenta filas totales y por tabla', () {
      final b = sample();
      expect(b.rowCount, 3);
      expect(b.rowsOf('workout_set'), 2);
      expect(b.rowsOf('muscle_group'), 0);
      expect(b.rowsOf('no_existe'), 0);
    });

    test('la hora se guarda en UTC aunque se cree en local', () {
      final b = BackupFile(
        createdAt: DateTime(2026, 11, 28, 18),
        appVersion: '1',
        schemaVersion: 5,
        tables: const {},
      );
      expect(b.toJson()['createdAt'], endsWith('Z'));
    });

    test('un archivo sin ajustes se lee con ajustes vacíos', () {
      final json = valid()..remove('preferences');
      expect(BackupFile.decode(gz(json)).preferences, isEmpty);
    });

    test('ignora campos desconocidos (compatibilidad hacia adelante)', () {
      final json = valid()..['campoNuevo'] = {'x': 1};
      expect(BackupFile.decode(gz(json)).schemaVersion, 5);
    });
  });

  group('archivos que no se pueden leer', () {
    BackupProblem problemOf(List<int> bytes) {
      try {
        BackupFile.decode(bytes);
      } on BackupFormatException catch (e) {
        return e.problem;
      }
      fail('debía fallar');
    }

    test('no comprimido', () {
      expect(
        problemOf(utf8.encode('{"format":"ascend-backup"}')),
        BackupProblem.notCompressed,
      );
      expect(problemOf(const []), BackupProblem.notCompressed);
    });

    test('comprimido pero no es JSON', () {
      expect(
        problemOf(gzip.encode(utf8.encode('hola'))),
        BackupProblem.notJson,
      );
    });

    test('JSON de otra cosa', () {
      expect(problemOf(gz({'hola': 1})), BackupProblem.notABackup);
      expect(problemOf(gz([1, 2])), BackupProblem.notABackup);
      expect(
        problemOf(gz({...valid(), 'format': 'otra-app'})),
        BackupProblem.notABackup,
      );
    });

    test('creado por una versión más nueva del formato', () {
      expect(
        problemOf(gz({...valid(), 'formatVersion': backupFormatVersion + 1})),
        BackupProblem.newerFormat,
      );
    });

    test('versión de formato inválida', () {
      expect(
        problemOf(gz({...valid(), 'formatVersion': 0})),
        BackupProblem.malformed,
      );
      expect(
        problemOf(gz({...valid(), 'formatVersion': 'x'})),
        BackupProblem.malformed,
      );
    });

    test('faltan datos o están mal formados', () {
      for (final key in [
        'tables',
        'createdAt',
        'appVersion',
        'schemaVersion',
      ]) {
        expect(
          problemOf(gz(valid()..remove(key))),
          BackupProblem.malformed,
          reason: 'sin $key',
        );
      }
      expect(
        problemOf(
          gz({
            ...valid(),
            'tables': {'exercise': 'no es lista'},
          }),
        ),
        BackupProblem.malformed,
      );
      expect(
        problemOf(gz({...valid(), 'createdAt': 'ayer'})),
        BackupProblem.malformed,
      );
    });
  });

  group('nombre del archivo (§5.6)', () {
    test('ascend-backup-AAAA-MM-DD.ascend', () {
      expect(
        backupFileName(DateTime(2026, 11, 28)),
        'ascend-backup-2026-11-28.ascend',
      );
      expect(
        backupFileName(DateTime(2026, 1, 5, 23, 59)),
        'ascend-backup-2026-01-05.ascend',
      );
    });
  });
}
