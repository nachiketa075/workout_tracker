/// Which side of the body a muscle diagram shows.
enum BodyView { front, back }

/// Individually drawable and highlightable areas of the muscle diagrams.
///
/// Deep muscles that cannot be seen from the surface (e.g. vastus
/// intermedius) are shown at the location of the muscle that covers them.
enum MuscleRegion {
  // Chest
  upperChest,
  midChest,
  lowerChest,
  serratusAnterior,

  // Shoulders
  anteriorDeltoid,
  lateralDeltoid,
  posteriorDeltoid,
  supraspinatus,
  infraspinatus,

  // Back
  upperTrapezius,
  middleTrapezius,
  lowerTrapezius,
  rhomboids,
  latissimusDorsi,
  teresMajor,
  erectorSpinae,
  levatorScapulae,

  // Upper arm
  biceps,
  brachialis,
  tricepsLongHead,
  tricepsLateralHead,
  tricepsMedialHead,
  anconeus,

  // Forearm
  brachioradialis,
  forearmFlexors,
  forearmExtensors,

  // Core
  rectusAbdominis,
  obliques,
  hipFlexors,

  // Hips
  gluteusMaximus,
  gluteusMedius,
  tensorFasciaeLatae,
  adductors,

  // Thigh
  rectusFemoris,
  vastusLateralis,
  vastusMedialis,
  bicepsFemoris,
  semitendinosus,

  // Lower leg
  gastrocnemius,
  soleus,
}
