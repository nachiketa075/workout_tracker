import 'package:flutter/foundation.dart';

import 'muscle_region.dart';

/// The twelve muscle groups covered by the Guide's anatomy library.
enum MuscleGroupId {
  chest,
  back,
  shoulders,
  biceps,
  triceps,
  forearms,
  quadriceps,
  hamstrings,
  glutes,
  adductorsAbductors,
  calves,
  absCore,
}

/// One labelled muscle within a [MuscleGroupInfo].
@immutable
class AnatomyMuscle {
  const AnatomyMuscle({
    required this.simpleName,
    required this.anatomicalName,
    required this.regions,
    this.note,
    this.showMarker = true,
  });

  /// Everyday name (e.g. 'Upper Chest').
  final String simpleName;

  /// Anatomical name (e.g. 'Pectoralis Major, Clavicular Head').
  final String anatomicalName;

  /// Diagram regions to highlight for this muscle. Deep muscles use the
  /// region of the muscle that covers them.
  final Set<MuscleRegion> regions;

  /// Extra context, e.g. that the muscle lies beneath another one.
  final String? note;

  /// Whether this muscle gets its own numbered label on the diagram. Deep
  /// muscles that share a region with a surface muscle do not.
  final bool showMarker;
}

/// Educational content for one muscle group.
@immutable
class MuscleGroupInfo {
  const MuscleGroupInfo({
    required this.id,
    required this.name,
    required this.location,
    required this.muscles,
    required this.function,
    required this.techniqueTips,
    required this.commonMistakes,
  });

  final MuscleGroupId id;

  /// Group name (e.g. 'Quadriceps').
  final String name;

  /// Simple description of where the group is (e.g. 'Front Thigh').
  final String location;

  final List<AnatomyMuscle> muscles;

  /// What the muscles do.
  final String function;

  final List<String> techniqueTips;
  final List<String> commonMistakes;

  /// Every diagram region belonging to this group.
  Set<MuscleRegion> get regions => {
        for (final muscle in muscles) ...muscle.regions,
      };
}

/// Where a muscle label used in the workout plan sits anatomically.
@immutable
class MuscleTarget {
  const MuscleTarget(this.group, this.regions);

  final MuscleGroupId group;
  final Set<MuscleRegion> regions;
}
