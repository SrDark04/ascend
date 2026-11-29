import 'package:ascend/domain/backup/backup_file.dart';

/// Lee todas las tablas de la BD para el respaldo, en una sola lectura
/// consistente (si la app escribe mientras tanto, el respaldo no mezcla
/// estados).
abstract interface class BackupDataSource {
  /// Versión del esquema de la BD que se está respaldando.
  Future<int> schemaVersion();

  /// Nombre de tabla → todas sus filas, incluidas las borradas lógicamente.
  Future<Map<String, List<BackupRow>>> dumpTables();
}

/// Guarda el archivo del respaldo en un lugar temporal desde el que se
/// comparte. El usuario decide después a dónde va (Drive, PC, correo…).
abstract interface class BackupStore {
  /// Escribe [bytes] y devuelve la ruta. Sustituye respaldos temporales
  /// anteriores: el archivo contiene datos sin cifrar y no debe acumularse.
  Future<String> write(String fileName, List<int> bytes);
}
