import 'package:ascend/domain/exercises/exercise.dart';
import 'package:ascend/domain/exercises/exercise_guide.dart';
import 'package:ascend/l10n/gen/app_localizations.dart';

/// Textos de los códigos del dominio de ejercicios.
extension ExerciseL10n on AppLocalizations {
  String equipmentName(Equipment e) => switch (e) {
    Equipment.barbell => equipmentBarbell,
    Equipment.dumbbell => equipmentDumbbell,
    Equipment.machine => equipmentMachine,
    Equipment.smithMachine => equipmentSmithMachine,
    Equipment.cable => equipmentCable,
    Equipment.pullupBar => equipmentPullupBar,
    Equipment.bodyweight => equipmentBodyweight,
    Equipment.kettlebell => equipmentKettlebell,
    Equipment.ezBar => equipmentEzBar,
    Equipment.band => equipmentBand,
    Equipment.other => equipmentOther,
  };

  String movementPatternName(MovementPattern p) => switch (p) {
    MovementPattern.squat => patternSquat,
    MovementPattern.hinge => patternHinge,
    MovementPattern.lunge => patternLunge,
    MovementPattern.legPress => patternLegPress,
    MovementPattern.legExtension => patternLegExtension,
    MovementPattern.legCurl => patternLegCurl,
    MovementPattern.hipThrust => patternHipThrust,
    MovementPattern.calfRaise => patternCalfRaise,
    MovementPattern.horizontalPush => patternHorizontalPush,
    MovementPattern.pushUp => patternPushUp,
    MovementPattern.verticalPush => patternVerticalPush,
    MovementPattern.verticalPull => patternVerticalPull,
    MovementPattern.verticalPullSeated => patternVerticalPullSeated,
    MovementPattern.row => patternRow,
    MovementPattern.rowSeated => patternRowSeated,
    MovementPattern.curl => patternCurl,
    MovementPattern.tricepsPushdown => patternTricepsPushdown,
    MovementPattern.tricepsOverhead => patternTricepsOverhead,
    MovementPattern.frontRaise => patternFrontRaise,
    MovementPattern.lateralRaise => patternLateralRaise,
    MovementPattern.fly => patternFly,
    MovementPattern.shrug => patternShrug,
    MovementPattern.hipAbduction => patternHipAbduction,
    MovementPattern.hipAdduction => patternHipAdduction,
    MovementPattern.pullover => patternPullover,
    MovementPattern.dip => patternDip,
    MovementPattern.hangingLegRaise => patternHangingLegRaise,
    MovementPattern.crunch => patternCrunch,
    MovementPattern.plank => patternPlank,
    MovementPattern.hipExtension => patternHipExtension,
    MovementPattern.swing => patternSwing,
    MovementPattern.carry => patternCarry,
    MovementPattern.pallofPress => patternPallofPress,
    MovementPattern.invertedRow => patternInvertedRow,
    MovementPattern.facePull => patternFacePull,
    MovementPattern.wristCurl => patternWristCurl,
    MovementPattern.wristRoller => patternWristRoller,
    MovementPattern.pinchHold => patternPinchHold,
    MovementPattern.kickbackStanding => patternKickbackStanding,
    MovementPattern.kickbackQuadruped => patternKickbackQuadruped,
    MovementPattern.deadBug => patternDeadBug,
    MovementPattern.superman => patternSuperman,
    MovementPattern.turkishGetUp => patternTurkishGetUp,
    MovementPattern.lyingLegRaise => patternLyingLegRaise,
    MovementPattern.hollowHold => patternHollowHold,
    MovementPattern.birdDog => patternBirdDog,
    MovementPattern.lSit => patternLSit,
  };

  String muscleRegionName(MuscleRegion r) => switch (r) {
    MuscleRegion.upper => muscleRegionUpper,
    MuscleRegion.lower => muscleRegionLower,
    MuscleRegion.core => muscleRegionCore,
  };

  String mechanicsName(Mechanics m) => switch (m) {
    Mechanics.compound => mechanicsCompound,
    Mechanics.isolation => mechanicsIsolation,
  };

  String exerciseError(ExerciseDraftError e) => switch (e) {
    ExerciseDraftError.nameTooShort => exerciseErrorNameShort(
      ExerciseRules.minNameLength,
    ),
    ExerciseDraftError.nameTooLong => exerciseErrorNameLong(
      ExerciseRules.maxNameLength,
    ),
    ExerciseDraftError.duplicateName => exerciseErrorDuplicate,
    ExerciseDraftError.missingEquipment => exerciseErrorEquipment,
    ExerciseDraftError.missingMechanics => exerciseErrorMechanics,
    ExerciseDraftError.missingPrimaryMuscle => exerciseErrorPrimary,
    ExerciseDraftError.muscleBothPrimaryAndSecondary => exerciseErrorBoth,
    ExerciseDraftError.notesTooLong => exerciseErrorNotesLong(
      ExerciseRules.maxNotesLength,
    ),
  };
}
