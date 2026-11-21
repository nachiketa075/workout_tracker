import '../domain/muscle_group.dart';
import '../domain/muscle_region.dart';

/// Anatomy library for the Guide: the twelve muscle groups, and where each
/// muscle label used in the workout plan sits on the body diagrams.
abstract final class MuscleAtlas {
  static const List<MuscleGroupInfo> groups = [
    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.chest,
      name: 'Chest',
      location: 'Front of the Upper Torso',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Upper Chest',
          anatomicalName: 'Pectoralis Major, Clavicular Head',
          regions: {MuscleRegion.upperChest},
        ),
        AnatomyMuscle(
          simpleName: 'Mid Chest',
          anatomicalName: 'Pectoralis Major, Sternocostal Head',
          regions: {MuscleRegion.midChest},
        ),
        AnatomyMuscle(
          simpleName: 'Lower Chest',
          anatomicalName: 'Pectoralis Major, Lower Sternocostal Fibres',
          regions: {MuscleRegion.lowerChest},
        ),
        AnatomyMuscle(
          simpleName: 'Side Ribs',
          anatomicalName: 'Serratus Anterior',
          regions: {MuscleRegion.serratusAnterior},
        ),
      ],
      function:
          'The pectoralis major brings the upper arm forward and across the body '
          '(horizontal adduction), helps raise the arm forward and rotates it '
          'inward. Its upper (clavicular) fibres work hardest when you press on an '
          'incline; the lower fibres when you press on a decline or pull the arm '
          'down and across. The serratus anterior holds the shoulder blade against '
          'the ribcage and moves it forward as you press.',
      techniqueTips: [
        'Keep your shoulder blades gently pulled back and down so the chest, not '
            'the front of the shoulder, does most of the work.',
        'Lower under control until you feel a stretch across the chest, then '
            'press up and slightly inward.',
        'Think about bringing your upper arms toward the middle of your body, '
            'not just pushing the weight away.',
        'An incline of roughly 30° shifts the emphasis to the upper chest.',
      ],
      commonMistakes: [
        'Flaring the elbows straight out to 90°, which loads the front of the '
            'shoulder.',
        'Bouncing the bar or dumbbells off the chest.',
        'Letting the shoulders roll forward at the top of each rep.',
        'Cutting the range of motion short to lift heavier.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.back,
      name: 'Back',
      location: 'Rear of the Torso',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Lats',
          anatomicalName: 'Latissimus Dorsi',
          regions: {MuscleRegion.latissimusDorsi},
        ),
        AnatomyMuscle(
          simpleName: 'Lat Helper',
          anatomicalName: 'Teres Major',
          regions: {MuscleRegion.teresMajor},
        ),
        AnatomyMuscle(
          simpleName: 'Upper Traps',
          anatomicalName: 'Trapezius, Upper Fibres',
          regions: {MuscleRegion.upperTrapezius},
        ),
        AnatomyMuscle(
          simpleName: 'Mid Traps',
          anatomicalName: 'Trapezius, Middle Fibres',
          regions: {MuscleRegion.middleTrapezius},
        ),
        AnatomyMuscle(
          simpleName: 'Lower Traps',
          anatomicalName: 'Trapezius, Lower Fibres',
          regions: {MuscleRegion.lowerTrapezius},
        ),
        AnatomyMuscle(
          simpleName: 'Mid Back',
          anatomicalName: 'Rhomboid Major and Minor',
          regions: {MuscleRegion.rhomboids},
          note: 'Lie beneath the trapezius, between the shoulder blades.',
        ),
        AnatomyMuscle(
          simpleName: 'Lower Back',
          anatomicalName: 'Erector Spinae (Spinal Erectors)',
          regions: {MuscleRegion.erectorSpinae},
        ),
        AnatomyMuscle(
          simpleName: 'Side of Neck',
          anatomicalName: 'Levator Scapulae',
          regions: {MuscleRegion.levatorScapulae},
          note: 'Lies mostly beneath the upper trapezius.',
        ),
      ],
      function:
          'The lats and teres major pull the upper arm down and back toward the '
          'body, which powers pull-ups, pulldowns and rows. The trapezius and '
          'rhomboids move and steady the shoulder blades: the upper traps lift '
          'them, the middle traps and rhomboids squeeze them together, and the '
          'lower traps pull them down. The spinal erectors run along the spine '
          'and keep it straight and stable during lifts like the deadlift.',
      techniqueTips: [
        'Set your shoulder blades first, then drive with the elbows. Your hands '
            'are just hooks.',
        'For the lats, pull the elbows down and in toward your sides; for the '
            'mid back, pull them back and squeeze the shoulder blades together.',
        'Pause briefly in the squeezed position before lowering under control.',
        'Keep your chest up and spine neutral; don’t round to chase extra range.',
      ],
      commonMistakes: [
        'Using momentum or leaning far back to move the weight.',
        'Pulling mainly with the biceps so the back barely works.',
        'Shrugging the shoulders toward the ears during pulldowns and rows.',
        'Rounding the lower back under load, especially in deadlifts.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.shoulders,
      name: 'Shoulders',
      location: 'Cap of the Shoulder Joint',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Front Delts',
          anatomicalName: 'Anterior Deltoid',
          regions: {MuscleRegion.anteriorDeltoid},
        ),
        AnatomyMuscle(
          simpleName: 'Side Delts',
          anatomicalName: 'Lateral Deltoid',
          regions: {MuscleRegion.lateralDeltoid},
        ),
        AnatomyMuscle(
          simpleName: 'Rear Delts',
          anatomicalName: 'Posterior Deltoid',
          regions: {MuscleRegion.posteriorDeltoid},
        ),
        AnatomyMuscle(
          simpleName: 'Rotator Cuff (Top)',
          anatomicalName: 'Supraspinatus',
          regions: {MuscleRegion.supraspinatus},
          note: 'Lies beneath the trapezius, above the shoulder blade.',
        ),
        AnatomyMuscle(
          simpleName: 'Rotator Cuff (Back)',
          anatomicalName: 'Infraspinatus and Teres Minor',
          regions: {MuscleRegion.infraspinatus},
        ),
      ],
      function:
          'The deltoid caps the shoulder. The front head raises the arm forward '
          'and helps with pressing, the side head lifts the arm out to the side '
          'and gives the shoulders width, and the rear head pulls the arm back '
          'and out, balancing all the pressing work. The rotator cuff keeps the '
          'ball of the upper arm centred in its socket; the supraspinatus also '
          'helps start lifting the arm out to the side.',
      techniqueTips: [
        'For side delts, lead with the elbows and raise the arms out to the '
            'sides, stopping around shoulder height.',
        'For rear delts, keep the arc wide and avoid pinching the shoulder '
            'blades together too early.',
        'Press overhead with forearms vertical and ribs down; don’t arch the '
            'lower back.',
        'Use controlled, lighter loads for raises. Clean reps beat heavy swings.',
      ],
      commonMistakes: [
        'Swinging the body to get lateral raises up.',
        'Shrugging the traps during raises so the side delts do less.',
        'Pressing behind the neck or with a big lower-back arch.',
        'Neglecting rear delts compared with all the pressing work.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.biceps,
      name: 'Biceps',
      location: 'Front of the Upper Arm',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Biceps',
          anatomicalName: 'Biceps Brachii (Long and Short Heads)',
          regions: {MuscleRegion.biceps},
        ),
        AnatomyMuscle(
          simpleName: 'Under the Biceps',
          anatomicalName: 'Brachialis',
          regions: {MuscleRegion.brachialis},
          note: 'Mostly beneath the biceps; visible on the outer arm.',
        ),
      ],
      function:
          'The biceps brachii bends the elbow and turns the palm up '
          '(supination); its long head also crosses the shoulder. The brachialis '
          'sits underneath and is a pure, powerful elbow flexor that works with '
          'every grip, especially the neutral (hammer) grip.',
      techniqueTips: [
        'Keep the upper arms still, at your sides or on the preacher pad, so '
            'only the forearms move.',
        'Squeeze hard at the top with palms up, then lower slowly to almost '
            'straight arms.',
        'Use a neutral grip (hammer curls) to shift work toward the brachialis.',
      ],
      commonMistakes: [
        'Swinging the torso or using the hips to start the curl.',
        'Letting the elbows drift forward so the shoulders take over.',
        'Dropping the weight quickly on the way down.',
        'Stopping short of a full stretch at the bottom.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.triceps,
      name: 'Triceps',
      location: 'Back of the Upper Arm',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Long Head',
          anatomicalName: 'Triceps Brachii, Long Head',
          regions: {MuscleRegion.tricepsLongHead},
        ),
        AnatomyMuscle(
          simpleName: 'Lateral Head',
          anatomicalName: 'Triceps Brachii, Lateral Head',
          regions: {MuscleRegion.tricepsLateralHead},
        ),
        AnatomyMuscle(
          simpleName: 'Medial Head',
          anatomicalName: 'Triceps Brachii, Medial Head',
          regions: {MuscleRegion.tricepsMedialHead},
          note: 'Mostly deep; visible just above the elbow.',
        ),
        AnatomyMuscle(
          simpleName: 'Elbow Extensor',
          anatomicalName: 'Anconeus',
          regions: {MuscleRegion.anconeus},
        ),
      ],
      function:
          'The triceps straightens the elbow and makes up most of the upper '
          'arm. The long head also crosses the shoulder, so it is stretched and '
          'worked hardest with the arms overhead. The lateral and medial heads '
          'do much of the work in pushdowns and presses. The small anconeus '
          'assists elbow extension and steadies the joint.',
      techniqueTips: [
        'Keep the upper arms fixed and move only at the elbow.',
        'Fully straighten the arm and squeeze at the end of every rep.',
        'Use overhead extensions to load the long head in a stretched position.',
      ],
      commonMistakes: [
        'Letting the elbows flare out wide.',
        'Leaning over the cable and pushing with body weight.',
        'Stopping well short of full extension.',
        'Lowering heavy dumbbells too fast behind the head.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.forearms,
      name: 'Forearms',
      location: 'Lower Arm',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Upper Forearm',
          anatomicalName: 'Brachioradialis',
          regions: {MuscleRegion.brachioradialis},
        ),
        AnatomyMuscle(
          simpleName: 'Inner Forearm',
          anatomicalName: 'Wrist Flexors (Flexor Carpi Radialis and Ulnaris)',
          regions: {MuscleRegion.forearmFlexors},
        ),
        AnatomyMuscle(
          simpleName: 'Outer Forearm',
          anatomicalName: 'Wrist Extensors (Extensor Carpi Radialis and Ulnaris)',
          regions: {MuscleRegion.forearmExtensors},
        ),
        AnatomyMuscle(
          simpleName: 'Grip',
          anatomicalName: 'Finger Flexors (Flexor Digitorum)',
          regions: {MuscleRegion.forearmFlexors},
          note: 'Lie beneath the wrist flexors.',
          showMarker: false,
        ),
      ],
      function:
          'The wrist flexors on the palm side bend the wrist forward and, with '
          'the finger flexors, create grip strength. The wrist extensors on the '
          'back of the forearm pull the hand back and steady the wrist whenever '
          'you grip. The brachioradialis runs from the upper arm to the wrist and '
          'helps bend the elbow, especially with a thumbs-up grip.',
      techniqueTips: [
        'Rest your forearms on a bench or your thighs so only the wrists move.',
        'Use a full, slow range of motion.',
        'Keep loads light enough to control; forearm tendons prefer smooth reps.',
      ],
      commonMistakes: [
        'Moving the elbows or shoulders to swing the weight.',
        'Going so heavy the range of motion shrinks to a few centimetres.',
        'Jerking the wrist, which can irritate the tendons.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.quadriceps,
      name: 'Quadriceps',
      location: 'Front Thigh',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Centre Front Thigh',
          anatomicalName: 'Rectus Femoris',
          regions: {MuscleRegion.rectusFemoris},
        ),
        AnatomyMuscle(
          simpleName: 'Outer Thigh',
          anatomicalName: 'Vastus Lateralis',
          regions: {MuscleRegion.vastusLateralis},
        ),
        AnatomyMuscle(
          simpleName: 'Inner Teardrop',
          anatomicalName: 'Vastus Medialis',
          regions: {MuscleRegion.vastusMedialis},
        ),
        AnatomyMuscle(
          simpleName: 'Deep Front Thigh',
          anatomicalName: 'Vastus Intermedius',
          regions: {MuscleRegion.rectusFemoris},
          note: 'Deep: lies beneath the rectus femoris.',
          showMarker: false,
        ),
      ],
      function:
          'All four quadriceps muscles straighten the knee. The rectus femoris '
          'also crosses the hip and helps lift the thigh. Strong quads power '
          'squats, leg presses and standing up from a chair, and help support '
          'the knee.',
      techniqueTips: [
        'Let the knees travel forward over the toes as far as is comfortable; '
            'that is what loads the quads.',
        'Control the lowering phase and drive up through the whole foot.',
        'On leg extensions, pause and squeeze at the top for a moment.',
      ],
      commonMistakes: [
        'Letting the knees cave inward as you stand up.',
        'Using a very short range of motion to handle more weight.',
        'Snapping the knees into lockout under heavy load.',
        'Lifting the heels off the floor or platform.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.hamstrings,
      name: 'Hamstrings',
      location: 'Back of the Thigh',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Outer Hamstring',
          anatomicalName: 'Biceps Femoris',
          regions: {MuscleRegion.bicepsFemoris},
        ),
        AnatomyMuscle(
          simpleName: 'Inner Hamstrings',
          anatomicalName: 'Semitendinosus and Semimembranosus',
          regions: {MuscleRegion.semitendinosus},
        ),
      ],
      function:
          'The hamstrings bend the knee and extend the hip (move the thigh '
          'backward). Leg curls train their knee-bending role; deadlifts and '
          'other hip hinges train their hip-extension role. They also help '
          'stabilise the knee.',
      techniqueTips: [
        'On leg curls, keep your hips pressed into the pad and curl smoothly '
            'through the full range.',
        'Control the return; the lowering phase builds hamstring strength.',
        'In hip hinges, push the hips back until you feel a stretch behind the '
            'thighs, then stand up.',
      ],
      commonMistakes: [
        'Lifting the hips off the pad to swing the weight.',
        'Letting the weight stack crash between reps.',
        'Rounding the lower back instead of hinging at the hips.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.glutes,
      name: 'Glutes',
      location: 'Buttocks and Hips',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Glutes',
          anatomicalName: 'Gluteus Maximus',
          regions: {MuscleRegion.gluteusMaximus},
        ),
        AnatomyMuscle(
          simpleName: 'Upper Outer Hip',
          anatomicalName: 'Gluteus Medius',
          regions: {MuscleRegion.gluteusMedius},
        ),
        AnatomyMuscle(
          simpleName: 'Deep Outer Hip',
          anatomicalName: 'Gluteus Minimus',
          regions: {MuscleRegion.gluteusMedius},
          note: 'Deep: lies beneath the gluteus medius.',
          showMarker: false,
        ),
      ],
      function:
          'The gluteus maximus is the main hip extensor, driving you up out of '
          'squats, leg presses and deadlifts. The gluteus medius and minimus move '
          'the leg out to the side and, more importantly, keep the pelvis level '
          'and the knees tracking well when you stand or step on one leg.',
      techniqueTips: [
        'Drive through your heels and mid-foot and finish each rep by '
            'squeezing the glutes.',
        'Sit back and down in squats and leg presses so the hips, not only the '
            'knees, do the work.',
        'Keep the knees in line with the toes to keep the side glutes engaged.',
      ],
      commonMistakes: [
        'Over-arching the lower back at the top instead of extending the hips.',
        'Stopping squats or leg presses too high to reach the glutes.',
        'Letting the knees collapse inward.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.adductorsAbductors,
      name: 'Adductors and Abductors',
      location: 'Inner and Outer Thigh',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Inner Thigh',
          anatomicalName: 'Adductors (Longus, Brevis, Magnus) and Gracilis',
          regions: {MuscleRegion.adductors},
        ),
        AnatomyMuscle(
          simpleName: 'Outer Hip (Abductors)',
          anatomicalName: 'Gluteus Medius and Minimus',
          regions: {MuscleRegion.gluteusMedius},
        ),
        AnatomyMuscle(
          simpleName: 'Front Outer Hip',
          anatomicalName: 'Tensor Fasciae Latae',
          regions: {MuscleRegion.tensorFasciaeLatae},
        ),
      ],
      function:
          'The adductors pull the legs together and, especially the adductor '
          'magnus, help extend the hip at the bottom of squats and leg presses. '
          'The abductors (gluteus medius, gluteus minimus and tensor fasciae '
          'latae) move the leg out to the side and keep the pelvis and knees '
          'stable.',
      techniqueTips: [
        'In squats and leg presses, use a comfortable stance and go deep enough '
            'to feel the inner thighs stretch.',
        'Push the knees out in line with the toes; this engages the abductors.',
        'Keep the pelvis level when you step or stand on one leg.',
      ],
      commonMistakes: [
        'Letting the knees cave inward under load.',
        'Taking a stance so wide the hips feel pinched.',
        'Ignoring hip stability completely.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.calves,
      name: 'Calves',
      location: 'Back of the Lower Leg',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Calves',
          anatomicalName: 'Gastrocnemius (Medial and Lateral Heads)',
          regions: {MuscleRegion.gastrocnemius},
        ),
        AnatomyMuscle(
          simpleName: 'Deep Calf',
          anatomicalName: 'Soleus',
          regions: {MuscleRegion.soleus},
          note: 'Lies mostly beneath the gastrocnemius.',
        ),
      ],
      function:
          'Both muscles point the foot down through the Achilles tendon. The '
          'gastrocnemius also crosses the knee, so it works hardest with straight '
          'legs. The soleus works hardest with bent knees, as in seated calf '
          'raises, and is key for walking and running endurance.',
      techniqueTips: [
        'Use a full range: let the heels drop into a deep stretch, then rise as '
            'high as possible.',
        'Pause for a second at the top and at the bottom.',
        'On seated calf raises, only the ankles move; the knees stay still.',
      ],
      commonMistakes: [
        'Bouncing at the bottom, using the Achilles tendon like a spring.',
        'Doing quick, half-range reps.',
        'Bending the knees to push the weight up.',
      ],
    ),

    // -------------------------------------------------------------------------
    MuscleGroupInfo(
      id: MuscleGroupId.absCore,
      name: 'Abs and Core',
      location: 'Front and Sides of the Waist',
      muscles: [
        AnatomyMuscle(
          simpleName: 'Abs (Six-Pack)',
          anatomicalName: 'Rectus Abdominis',
          regions: {MuscleRegion.rectusAbdominis},
        ),
        AnatomyMuscle(
          simpleName: 'Side Abs',
          anatomicalName: 'External and Internal Obliques',
          regions: {MuscleRegion.obliques},
        ),
        AnatomyMuscle(
          simpleName: 'Deep Core',
          anatomicalName: 'Transversus Abdominis',
          regions: {MuscleRegion.obliques},
          note: 'Deep: wraps around the waist beneath the obliques.',
          showMarker: false,
        ),
        AnatomyMuscle(
          simpleName: 'Hip Flexors',
          anatomicalName: 'Iliopsoas',
          regions: {MuscleRegion.hipFlexors},
          note: 'Mostly deep; runs from the lower spine to the top of the thigh.',
        ),
      ],
      function:
          'The rectus abdominis curls the spine and tilts the pelvis backward. '
          'The obliques rotate and side-bend the torso and resist twisting. The '
          'transversus abdominis braces the midsection like a belt. The hip '
          'flexors lift the thighs toward the chest, which is why leg raises '
          'also work them strongly.',
      techniqueTips: [
        'In leg raises, curl the pelvis up toward the ribs instead of only '
            'lifting the legs.',
        'Breathe out as you raise, and lower slowly without swinging.',
        'Brace your core before heavy lifts like squats and deadlifts.',
      ],
      commonMistakes: [
        'Swinging on the bar and using momentum.',
        'Letting the lower back arch so the hip flexors do all the work.',
        'Rushing reps instead of controlling each one.',
      ],
    ),
  ];

  /// Every muscle label used in the workout plan, mapped to its group and
  /// diagram regions.
  static const Map<String, MuscleTarget> targets = {
    // Chest
    'Upper Chest (Clavicular Head of Pectoralis Major)':
        MuscleTarget(MuscleGroupId.chest, {MuscleRegion.upperChest}),
    'Mid/Overall Chest (Pectoralis Major)': MuscleTarget(MuscleGroupId.chest, {
      MuscleRegion.upperChest,
      MuscleRegion.midChest,
      MuscleRegion.lowerChest,
    }),
    'Lower Chest Emphasis (Sternocostal Fibres of Pectoralis Major)':
        MuscleTarget(MuscleGroupId.chest, {MuscleRegion.lowerChest}),
    'Pectoralis Major (Overall Chest)': MuscleTarget(MuscleGroupId.chest, {
      MuscleRegion.upperChest,
      MuscleRegion.midChest,
      MuscleRegion.lowerChest,
    }),
    'Pectoralis Major (Chest)': MuscleTarget(MuscleGroupId.chest, {
      MuscleRegion.upperChest,
      MuscleRegion.midChest,
      MuscleRegion.lowerChest,
    }),
    'Serratus Anterior (Side Ribs)':
        MuscleTarget(MuscleGroupId.chest, {MuscleRegion.serratusAnterior}),

    // Back
    'Latissimus Dorsi (Lats)':
        MuscleTarget(MuscleGroupId.back, {MuscleRegion.latissimusDorsi}),
    'Teres Major': MuscleTarget(MuscleGroupId.back, {MuscleRegion.teresMajor}),
    'Rhomboids (Mid Back)':
        MuscleTarget(MuscleGroupId.back, {MuscleRegion.rhomboids}),
    'Middle Trapezius (Mid Traps)':
        MuscleTarget(MuscleGroupId.back, {MuscleRegion.middleTrapezius}),
    'Upper Trapezius (Upper Traps)':
        MuscleTarget(MuscleGroupId.back, {MuscleRegion.upperTrapezius}),
    'Trapezius (Traps)': MuscleTarget(MuscleGroupId.back, {
      MuscleRegion.upperTrapezius,
      MuscleRegion.middleTrapezius,
      MuscleRegion.lowerTrapezius,
    }),
    'Spinal Erectors (Lower Back)':
        MuscleTarget(MuscleGroupId.back, {MuscleRegion.erectorSpinae}),
    'Upper Back': MuscleTarget(MuscleGroupId.back, {
      MuscleRegion.rhomboids,
      MuscleRegion.middleTrapezius,
      MuscleRegion.lowerTrapezius,
    }),
    'Levator Scapulae (Side of Neck)':
        MuscleTarget(MuscleGroupId.back, {MuscleRegion.levatorScapulae}),

    // Shoulders
    'Anterior Deltoids (Front Delts)':
        MuscleTarget(MuscleGroupId.shoulders, {MuscleRegion.anteriorDeltoid}),
    'Lateral Deltoids (Side Delts)':
        MuscleTarget(MuscleGroupId.shoulders, {MuscleRegion.lateralDeltoid}),
    'Posterior Deltoids (Rear Delts)':
        MuscleTarget(MuscleGroupId.shoulders, {MuscleRegion.posteriorDeltoid}),
    'Supraspinatus (Rotator Cuff)':
        MuscleTarget(MuscleGroupId.shoulders, {MuscleRegion.supraspinatus}),

    // Biceps
    'Biceps': MuscleTarget(MuscleGroupId.biceps, {MuscleRegion.biceps}),
    'Biceps Brachii': MuscleTarget(MuscleGroupId.biceps, {MuscleRegion.biceps}),
    'Biceps Brachii (Long and Short Heads)':
        MuscleTarget(MuscleGroupId.biceps, {MuscleRegion.biceps}),
    'Brachialis': MuscleTarget(MuscleGroupId.biceps, {MuscleRegion.brachialis}),

    // Triceps
    'Triceps': MuscleTarget(MuscleGroupId.triceps, {
      MuscleRegion.tricepsLongHead,
      MuscleRegion.tricepsLateralHead,
      MuscleRegion.tricepsMedialHead,
    }),
    'Triceps Brachii': MuscleTarget(MuscleGroupId.triceps, {
      MuscleRegion.tricepsLongHead,
      MuscleRegion.tricepsLateralHead,
      MuscleRegion.tricepsMedialHead,
    }),
    'Triceps Long Head':
        MuscleTarget(MuscleGroupId.triceps, {MuscleRegion.tricepsLongHead}),
    'Triceps Lateral Head':
        MuscleTarget(MuscleGroupId.triceps, {MuscleRegion.tricepsLateralHead}),
    'Triceps Medial Head':
        MuscleTarget(MuscleGroupId.triceps, {MuscleRegion.tricepsMedialHead}),
    'Anconeus (Small Elbow Extensor)':
        MuscleTarget(MuscleGroupId.triceps, {MuscleRegion.anconeus}),

    // Forearms
    'Forearm Wrist Flexors (Inner Forearm)':
        MuscleTarget(MuscleGroupId.forearms, {MuscleRegion.forearmFlexors}),
    'Forearm Wrist Extensors (Outer Forearm)':
        MuscleTarget(MuscleGroupId.forearms, {MuscleRegion.forearmExtensors}),
    'Finger Flexors (Grip)':
        MuscleTarget(MuscleGroupId.forearms, {MuscleRegion.forearmFlexors}),
    'Forearms (Grip)':
        MuscleTarget(MuscleGroupId.forearms, {MuscleRegion.forearmFlexors}),
    'Brachioradialis (Upper Forearm)':
        MuscleTarget(MuscleGroupId.forearms, {MuscleRegion.brachioradialis}),

    // Quadriceps
    'Quadriceps (Quads)': MuscleTarget(MuscleGroupId.quadriceps, {
      MuscleRegion.rectusFemoris,
      MuscleRegion.vastusLateralis,
      MuscleRegion.vastusMedialis,
    }),
    'Quadriceps (Rectus Femoris, Vastus Lateralis, Vastus Medialis, Vastus Intermedius)':
        MuscleTarget(MuscleGroupId.quadriceps, {
      MuscleRegion.rectusFemoris,
      MuscleRegion.vastusLateralis,
      MuscleRegion.vastusMedialis,
    }),

    // Hamstrings
    'Hamstrings': MuscleTarget(MuscleGroupId.hamstrings, {
      MuscleRegion.bicepsFemoris,
      MuscleRegion.semitendinosus,
    }),

    // Glutes
    'Gluteus Maximus (Glutes)':
        MuscleTarget(MuscleGroupId.glutes, {MuscleRegion.gluteusMaximus}),

    // Adductors
    'Adductors (Inner Thighs)':
        MuscleTarget(MuscleGroupId.adductorsAbductors, {MuscleRegion.adductors}),

    // Calves
    'Gastrocnemius (Calves)':
        MuscleTarget(MuscleGroupId.calves, {MuscleRegion.gastrocnemius}),
    'Soleus (Deep Calf)':
        MuscleTarget(MuscleGroupId.calves, {MuscleRegion.soleus}),

    // Abs and core
    'Rectus Abdominis (Abs)':
        MuscleTarget(MuscleGroupId.absCore, {MuscleRegion.rectusAbdominis}),
    'Obliques (Side Abs)':
        MuscleTarget(MuscleGroupId.absCore, {MuscleRegion.obliques}),
    'Hip Flexors (Iliopsoas)':
        MuscleTarget(MuscleGroupId.absCore, {MuscleRegion.hipFlexors}),
  };

  /// The group info for [id].
  static MuscleGroupInfo group(MuscleGroupId id) =>
      groups.firstWhere((g) => g.id == id);

  /// Where the plan's muscle [label] sits, or null if it is not mapped.
  static MuscleTarget? targetFor(String label) => targets[label];
}
