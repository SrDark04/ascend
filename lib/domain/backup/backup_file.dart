/// Formato del archivo de respaldo `.ascend` (§5.6). Dart puro (solo usa
/// `dart:convert` y la compresión gzip de la biblioteca estándar).
library;

import 'dart:convert';
import 'dart:io' show gzip;

/// Identifica a los archivos de Ascend (distingue un `.ascend` de otro JSON).
const backupFormatName = 'ascend-backup';

/// Versión del FORMATO del archivo (no del esquema de la BD). Sube solo si
/// cambia la estructura del contenedor; restaurar rechaza las más nuevas.
const backupFormatVersion = 1;

/// Una fila de una tabla, tal como la serializa Drift (`toJson`).
typedef BackupRow = Map<String, Object?>;

/// Por qué no se pudo leer un archivo como respaldo de Ascend.
enum BackupProblem {
  /// No es un archivo comprimido con gzip.
  notCompressed,

  /// Descomprime, pero no es un JSON válido.
  notJson,

  /// Es un JSON, pero no un respaldo de Ascend.
  notABackup,

  /// Lo creó una versión más nueva de la app.
  newerFormat,

  /// Es de Ascend pero le falta algo o está mal formado.
  malformed,
}

class BackupFormatException implements Exception {
  const new(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'BackupFormatException(${problem.name})';
}

/// Contenido de un respaldo: todas las filas de todas las tablas (incluidas
/// las borradas lógicamente, para poder fusionar después) más los ajustes.
final class BackupFile {
  const new({
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    required this.tables,
    this.preferences = const {},
    this.formatVersion = backupFormatVersion,
  });

  /// Lee y valida un archivo `.ascend`. Lanza [BackupFormatException].
  factory decode(List<int> bytes) {
    // Firma de gzip: sin ella ni se intenta (un vacío «descomprime» a nada).
    if (bytes.length < 2 || bytes[0] != 0x1f || bytes[1] != 0x8b) {
      throw const BackupFormatException(BackupProblem.notCompressed);
    }
    final List<int> raw;
    try {
      raw = gzip.decode(bytes);
    } on Object {
      throw const BackupFormatException(BackupProblem.notCompressed);
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(raw));
    } on Object {
      throw const BackupFormatException(BackupProblem.notJson);
    }
    if (json is! Map<String, Object?> || json['format'] != backupFormatName) {
      throw const BackupFormatException(BackupProblem.notABackup);
    }
    final version = json['formatVersion'];
    if (version is! int || version < 1) {
      throw const BackupFormatException(BackupProblem.malformed);
    }
    if (version > backupFormatVersion) {
      throw const BackupFormatException(BackupProblem.newerFormat);
    }
    try {
      final tables = json['tables']! as Map<String, Object?>;
      return BackupFile(
        formatVersion: version,
        createdAt: DateTime.parse(json['createdAt']! as String),
        appVersion: json['appVersion']! as String,
        schemaVersion: json['schemaVersion']! as int,
        tables: {
          for (final MapEntry(:key, :value) in tables.entries)
            key: [
              for (final row in value! as List<Object?>)
                Map<String, Object?>.from(row! as Map<String, Object?>),
            ],
        },
        preferences: Map<String, String>.from(
          (json['preferences'] ?? const <String, String>{})
              as Map<String, Object?>,
        ),
      );
    } on Object {
      throw const BackupFormatException(BackupProblem.malformed);
    }
  }

  final int formatVersion;

  /// Momento de creación, en UTC.
  final DateTime createdAt;
  final String appVersion;

  /// `PRAGMA user_version` de la BD de origen: con él, restaurar sabe qué
  /// migraciones aplicar a un respaldo antiguo.
  final int schemaVersion;

  /// Nombre de tabla → sus filas.
  final Map<String, List<BackupRow>> tables;

  /// Ajustes del usuario (unidad, tema…) como texto.
  final Map<String, String> preferences;

  /// Total de filas de todas las tablas.
  int get rowCount => tables.values.fold(0, (n, rows) => n + rows.length);

  int rowsOf(String table) => tables[table]?.length ?? 0;

  Map<String, Object?> toJson() => {
    'format': backupFormatName,
    'formatVersion': formatVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'appVersion': appVersion,
    'schemaVersion': schemaVersion,
    'preferences': preferences,
    'tables': tables,
  };

  /// JSON comprimido con gzip: el contenido del archivo `.ascend`.
  List<int> encode() => gzip.encode(utf8.encode(jsonEncode(toJson())));
}

/// `ascend-backup-AAAA-MM-DD.ascend` (§5.6).
String backupFileName(DateTime when) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'ascend-backup-${when.year.toString().padLeft(4, '0')}-'
      '${two(when.month)}-${two(when.day)}.ascend';
}
