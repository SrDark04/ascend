import 'package:ascend/domain/common/local_date.dart';
import 'package:drift/drift.dart';

Type _typeOf<T>() => T;

/// Cómo se convierten los valores de las filas a JSON y de vuelta.
///
/// Drift ya sabe con tipos básicos; aquí se añaden dos reglas de Ascend:
/// - los instantes (`DateTime`) van como texto ISO 8601 (archivo legible,
///   independiente de la zona horaria);
/// - `LocalDate` va como `AAAA-MM-DD` (sin esto `jsonEncode` fallaría: es un
///   objeto propio).
///
/// Lo usan el respaldo y, más adelante, la restauración: ambos deben
/// coincidir al pie de la letra.
class BackupValueSerializer extends ValueSerializer {
  const new();

  static const _base = ValueSerializer.defaults(
    serializeDateTimeValuesAsString: true,
  );
  static final Type _localDate = _typeOf<LocalDate>();
  static final Type _localDateOrNull = _typeOf<LocalDate?>();

  @override
  T fromJson<T>(dynamic json) {
    if ((T == _localDate || T == _localDateOrNull) && json is String) {
      return LocalDate.parse(json) as T;
    }
    return _base.fromJson<T>(json);
  }

  @override
  dynamic toJson<T>(T value) {
    if (value is LocalDate) return value.toString();
    return _base.toJson<T>(value);
  }
}
