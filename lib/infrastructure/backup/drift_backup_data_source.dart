import 'package:ascend/application/ports/backup_ports.dart';
import 'package:ascend/domain/backup/backup_file.dart';
import 'package:ascend/infrastructure/backup/backup_value_serializer.dart';
import 'package:ascend/infrastructure/db/app_database.dart';
import 'package:drift/drift.dart';

/// Vuelca TODAS las tablas de la BD (`allTables`): si mañana se añade una
/// tabla, entra sola en el respaldo (una prueba lo vigila).
class DriftBackupDataSource implements BackupDataSource {
  const new(this._db);

  final AppDatabase _db;

  static const _serializer = BackupValueSerializer();

  @override
  Future<int> schemaVersion() async => _db.schemaVersion;

  @override
  Future<Map<String, List<BackupRow>>> dumpTables() {
    // Una transacción de lectura: todas las tablas del mismo instante.
    return _db.transaction(() async {
      final result = <String, List<BackupRow>>{};
      for (final table in _db.allTables) {
        result[table.actualTableName] = await _dump(table);
      }
      return result;
    });
  }

  Future<List<BackupRow>> _dump<T extends HasResultSet, D>(
    ResultSetImplementation<T, D> table,
  ) async {
    final rows = await _db.select(table).get();
    return [
      for (final r in rows) (r as DataClass).toJson(serializer: _serializer),
    ];
  }
}
