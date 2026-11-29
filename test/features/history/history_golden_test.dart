// goldenTest registra la prueba y devuelve un Future que no se espera.
// ignore_for_file: discarded_futures

import 'package:alchemist/alchemist.dart';
import 'package:ascend/domain/common/local_date.dart';
import 'package:ascend/domain/workout/history.dart';
import 'package:ascend/domain/workout/workout.dart';
import 'package:ascend/features/history/exercise_history_screen.dart';
import 'package:ascend/features/history/history_screen.dart';
import 'package:ascend/features/history/session_detail_screen.dart';
import 'package:ascend/features/workout/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/golden.dart';

LoggedSet set(
  int i, {
  SetType type = SetType.working,
  double kg = 100,
  int reps = 5,
  double? rir = 2,
}) => LoggedSet(
  id: 's$i',
  setIndex: i,
  type: type,
  weightKg: kg,
  reps: reps,
  rir: rir,
  completedAt: null,
);

final sessions = [
  SessionSummary(
    id: 'a',
    localDate: LocalDate(2026, 11, 20),
    startedAt: DateTime(2026, 11, 20, 18),
    endedAt: DateTime(2026, 11, 20, 19, 5),
    exerciseNames: const ['Press de banca con barra', 'Remo con barra'],
    setCount: 8,
    volumeKg: 4200,
    sessionRpe: 7.5,
  ),
  SessionSummary(
    id: 'b',
    localDate: LocalDate(2026, 11, 17),
    startedAt: DateTime(2026, 11, 17, 18),
    endedAt: DateTime(2026, 11, 17, 18, 52),
    exerciseNames: const ['Sentadilla con barra'],
    setCount: 4,
    volumeKg: 3000,
  ),
  SessionSummary(
    id: 'c',
    localDate: LocalDate(2026, 10, 30),
    startedAt: DateTime(2026, 10, 30, 18),
    endedAt: DateTime(2026, 10, 30, 18, 40),
    exerciseNames: const [
      'Peso muerto convencional',
      'Dominadas',
      'Curl con barra',
      'Press militar con barra',
    ],
    setCount: 12,
    volumeKg: 5400,
    sessionRpe: 8,
  ),
];

final detail = SessionDetail(
  id: 'a',
  localDate: LocalDate(2026, 11, 20),
  startedAt: DateTime(2026, 11, 20, 18),
  endedAt: DateTime(2026, 11, 20, 19, 5),
  sessionRpe: 7.5,
  notes: 'Buen día, el hombro sin molestias.',
  entries: [
    SessionEntry(
      id: 'x1',
      exerciseId: 'e1',
      exerciseName: 'Press de banca con barra',
      position: 0,
      sets: [
        set(0, type: SetType.warmup, kg: 40, reps: 10, rir: null),
        set(1),
        set(2, reps: 4, rir: 1),
      ],
    ),
    SessionEntry(
      id: 'x2',
      exerciseId: 'e2',
      exerciseName: 'Remo con barra',
      position: 1,
      sets: [set(0, kg: 70, reps: 10)],
    ),
  ],
);

final logs = [
  ExerciseSessionLog(
    sessionId: 'a',
    localDate: LocalDate(2026, 11, 20),
    sets: [
      set(0, type: SetType.warmup, kg: 40, reps: 10, rir: null),
      set(1),
    ],
  ),
  ExerciseSessionLog(
    sessionId: 'b',
    localDate: LocalDate(2026, 11, 13),
    sets: [set(0, kg: 95), set(1, kg: 95, reps: 4, rir: 1)],
  ),
];

Widget screen(Widget child, {double height = 640}) => SizedBox(
  height: height,
  child: ProviderScope(
    overrides: [
      historySessionsProvider.overrideWith((ref) => Stream.value(sessions)),
      exercisesWithHistoryProvider.overrideWith(
        (ref) => Stream.value([
          ExerciseHistoryItem(
            exerciseId: 'e1',
            name: 'Press de banca con barra',
            sessionCount: 2,
            lastDate: LocalDate(2026, 11, 20),
          ),
        ]),
      ),
      sessionDetailProvider.overrideWith((ref, id) => Stream.value(detail)),
      exerciseHistoryProvider.overrideWith((ref, id) => Stream.value(logs)),
    ],
    child: child,
  ),
);

void main() {
  goldenTest(
    'Historial: lista de sesiones en claro y oscuro',
    fileName: 'history_sessions',
    pumpBeforeTest: (t) async {
      await t.pump();
      await t.pump();
    },
    builder: () => GoldenTestGroup(
      columns: 2,
      children: themedScenarios(
        'sesiones',
        (_) => screen(const HistoryScreen()),
      ),
    ),
  );

  goldenTest(
    'Historial: detalle de sesión en claro y oscuro',
    fileName: 'history_session_detail',
    pumpBeforeTest: (t) async {
      await t.pump();
      await t.pump();
    },
    builder: () => GoldenTestGroup(
      columns: 2,
      children: themedScenarios(
        'detalle',
        (_) => screen(const SessionDetailScreen(sessionId: 'a'), height: 900),
      ),
    ),
  );

  goldenTest(
    'Historial: de un ejercicio en claro y oscuro',
    fileName: 'history_exercise',
    pumpBeforeTest: (t) async {
      await t.pump();
      await t.pump();
    },
    builder: () => GoldenTestGroup(
      columns: 2,
      children: themedScenarios(
        'ejercicio',
        (_) => screen(const ExerciseHistoryScreen(exerciseId: 'e1')),
      ),
    ),
  );
}
