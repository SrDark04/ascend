import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/infrastructure/backup/backup_value_serializer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const s = BackupValueSerializer();

  test('LocalDate va como AAAA-MM-DD y vuelve igual', () {
    final d = LocalDate(2026, 1, 5);
    expect(s.toJson<LocalDate>(d), '2026-01-05');
    expect(s.fromJson<LocalDate>('2026-01-05'), d);
  });

  test('LocalDate anulable: con valor y nulo', () {
    expect(s.toJson<LocalDate?>(null), isNull);
    expect(s.fromJson<LocalDate?>('2026-11-28'), LocalDate(2026, 11, 28));
    expect(s.fromJson<LocalDate?>(null), isNull);
  });

  test('los instantes van como texto ISO 8601 y conservan el momento', () {
    final t = DateTime.utc(2026, 11, 28, 15, 30, 12, 345);
    final text = s.toJson<DateTime>(t);
    expect(text, isA<String>());
    expect(s.fromJson<DateTime>(text), t);
  });

  test('números, texto y booleanos pasan igual', () {
    expect(s.toJson<double>(62.5), 62.5);
    expect(s.toJson<int>(8), 8);
    expect(s.toJson<String>('Ñandú'), 'Ñandú');
    expect(s.toJson<bool>(true), isTrue);
    expect(s.fromJson<double>(62.5), 62.5);
    expect(s.fromJson<int?>(null), isNull);
  });

  test(
    'un LocalDate inválido en el archivo falla (no se inventa una fecha)',
    () {
      expect(() => s.fromJson<LocalDate>('2026-02-30'), throwsFormatException);
    },
  );
}
