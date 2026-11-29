import 'package:ascend/domain/common/units.dart';
import 'package:ascend/domain/settings/theme_preference.dart';

/// Puerto de ajustes del usuario. Lo implementa la infraestructura
/// (shared_preferences) y se inyecta con Riverpod.
abstract interface class SettingsRepository {
  Future<ThemePreference> loadThemePreference();
  Future<void> saveThemePreference(ThemePreference preference);
  Future<WeightUnit> loadWeightUnit();
  Future<void> saveWeightUnit(WeightUnit unit);

  /// Si ya se mostró la explicación de los permisos del aviso de descanso
  /// (se muestra una sola vez; después se ofrece desde Perfil).
  Future<bool> loadRestPermissionPrompted();
  Future<void> saveRestPermissionPrompted({required bool shown});

  /// Cuándo se generó el último respaldo (UTC), o `null` si nunca.
  Future<DateTime?> loadLastBackupAt();
  Future<void> saveLastBackupAt(DateTime when);
}
