import 'package:ascend/app/app_config.dart';
import 'package:ascend/features/backup/backup_screen.dart';
import 'package:ascend/features/diagnostics/design_system_screen.dart';
import 'package:ascend/features/diagnostics/diagnostics_screen.dart';
import 'package:ascend/features/exercises/exercise_form_screen.dart';
import 'package:ascend/features/exercises/exercise_library_screen.dart';
import 'package:ascend/features/history/exercise_history_screen.dart';
import 'package:ascend/features/history/history_screen.dart';
import 'package:ascend/features/history/session_detail_screen.dart';
import 'package:ascend/features/levels/level_gallery_screen.dart';
import 'package:ascend/features/profile/profile_screen.dart';
import 'package:ascend/features/progress/progress_screen.dart';
import 'package:ascend/features/shell/app_shell.dart';
import 'package:ascend/features/today/today_screen.dart';
import 'package:ascend/features/workout/rest_permissions.dart';
import 'package:ascend/features/workout/train_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Rutas de la app (§7.4).
abstract final class AppRoutes {
  static const today = '/today';
  static const train = '/train';
  static const pickExercises = '/train/pick';
  static const exercises = '/train/exercises';
  static const exerciseNew = '/train/exercises/new';
  static String exerciseDetail(String id) => '/train/exercises/$id';
  static const history = '/history';
  static String historySession(String id) => '/history/session/$id';
  static String historyExercise(String id) => '/history/exercise/$id';
  static const progress = '/progress';
  static const profile = '/profile';
  static const restAlerts = '/profile/rest-alerts';
  static const backup = '/profile/backup';
  static const diagnostics = '/profile/diagnostics';
  static const designSystem = '/profile/diagnostics/design-system';
  static const levelGallery = '/profile/diagnostics/levels';
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter(ref.watch(appConfigProvider));
  ref.onDispose(router.dispose);
  return router;
});

/// go_router con `StatefulShellRoute`: 5 pestañas que conservan su estado.
GoRouter buildRouter(AppConfig config, {String? initialLocation}) {
  // Las herramientas de desarrollo no existen en prod aunque se escriba
  // la ruta a mano.
  String? devOnly(GoRouterState state) =>
      config.isDev ? null : AppRoutes.diagnostics;

  return GoRouter(
    initialLocation: initialLocation ?? AppRoutes.today,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (_, _) => const TodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.train,
                builder: (_, _) => const TrainScreen(),
                routes: [
                  // Elegir ejercicios para la sesión (devuelve sus ids).
                  GoRoute(
                    path: 'pick',
                    builder: (_, _) =>
                        const ExerciseLibraryScreen(pickMode: true),
                  ),
                  GoRoute(
                    path: 'exercises',
                    builder: (_, _) => const ExerciseLibraryScreen(),
                    routes: [
                      // «new» va antes que «:id» para que no se confundan.
                      GoRoute(
                        path: 'new',
                        builder: (_, _) => const ExerciseFormScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (_, state) => ExerciseFormScreen(
                          exerciseId: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (_, _) => const HistoryScreen(),
                routes: [
                  GoRoute(
                    path: 'session/:id',
                    builder: (_, state) => SessionDetailScreen(
                      sessionId: state.pathParameters['id']!,
                    ),
                  ),
                  GoRoute(
                    path: 'exercise/:id',
                    builder: (_, state) => ExerciseHistoryScreen(
                      exerciseId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.progress,
                builder: (_, _) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'rest-alerts',
                    builder: (_, _) => const RestAlertsScreen(),
                  ),
                  GoRoute(
                    path: 'backup',
                    builder: (_, _) => const BackupScreen(),
                  ),
                  GoRoute(
                    path: 'diagnostics',
                    builder: (_, _) => const DiagnosticsScreen(),
                    routes: [
                      GoRoute(
                        path: 'design-system',
                        redirect: (_, state) => devOnly(state),
                        builder: (_, _) => const DesignSystemScreen(),
                      ),
                      GoRoute(
                        path: 'levels',
                        redirect: (_, state) => devOnly(state),
                        builder: (_, _) => const LevelGalleryScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
