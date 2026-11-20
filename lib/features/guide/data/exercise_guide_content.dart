import 'package:flutter/foundation.dart';

/// How-to content for one exercise. Muscle targets, sets, reps and intensity
/// are NOT stored here: the Guide reads those from the workout plan.
@immutable
class ExerciseGuideContent {
  const ExerciseGuideContent({
    required this.overview,
    required this.startingPosition,
    required this.steps,
    required this.focusCues,
    required this.commonMistakes,
    required this.safety,
  });

  final String overview;
  final String startingPosition;
  final List<String> steps;
  final List<String> focusCues;
  final List<String> commonMistakes;
  final List<String> safety;
}

/// Instructional content keyed by exercise name (the exercise's ID).
abstract final class ExerciseGuideLibrary {
  static ExerciseGuideContent? forExercise(String name) => content[name];

  static const Map<String, ExerciseGuideContent> content = {
    // ---------------------------------------------------------------- Back --
    'Deadlift': ExerciseGuideContent(
      overview:
          'A hip-hinge lift that raises a loaded barbell from the floor. It trains '
          'the whole back of the body: glutes, hamstrings and the spinal erectors '
          'that keep your back straight. In your plan it is technique-focused: '
          'build clean, repeatable reps and only go heavy after medical clearance.',
      startingPosition:
          'Feet hip-width apart with the bar over the middle of your feet. Hinge '
          'at the hips and bend the knees to grip the bar just outside your legs. '
          'Shins touch the bar, back flat, chest up.',
      steps: [
        'Breathe in and brace your core as if about to be pushed.',
        'Take the slack out of the bar, then push the floor away with your legs, '
            'keeping the bar against your shins.',
        'Once the bar passes the knees, drive the hips forward to stand tall. '
            'Finish by squeezing the glutes, not by leaning back.',
        'Lower by pushing the hips back first, then bend the knees once the bar '
            'passes them.',
      ],
      focusCues: [
        'Feel the glutes and hamstrings load as you push the hips back.',
        'Keep the lats tight so the bar stays close to your body.',
        'Think “push the floor away”, not “pull with the back”.',
      ],
      commonMistakes: [
        'Rounding the lower back to reach the bar.',
        'Letting the bar drift away from the legs.',
        'Jerking the bar off the floor instead of building tension first.',
        'Leaning back excessively at the top.',
      ],
      safety: [
        'Go heavy only after medical clearance. Until then, use loads you can '
            'lift with perfect form.',
        'Stop the set if your back position changes or you feel sharp pain.',
        'Reset your position between reps instead of bouncing the weight.',
      ],
    ),
    'Lat Pulldown': ExerciseGuideContent(
      overview:
          'A vertical cable pull that trains the lats, the large muscles that give '
          'your back its width.',
      startingPosition:
          'Sit with thighs secured under the pad. Grip the bar slightly wider '
          'than shoulder-width, arms straight, chest up and a slight lean back.',
      steps: [
        'Pull the shoulders down away from your ears.',
        'Drive the elbows down toward your sides, bringing the bar to your upper '
            'chest.',
        'Pause briefly with the chest up and the lats squeezed.',
        'Let the bar rise under control until the arms are straight and the lats '
            'are stretched.',
      ],
      focusCues: [
        'Your hands are hooks; pull with the elbows.',
        'Feel the squeeze along the sides of your back, below the armpits.',
      ],
      commonMistakes: [
        'Leaning far back and turning it into a row.',
        'Pulling the bar behind the neck.',
        'Letting the shoulders shrug up at the top.',
      ],
      safety: [
        'Don’t let the weight stack yank your arms up; control the return.',
        'Always pull to the front, never behind the neck.',
      ],
    ),
    'Dumbbell Row / Seated Cable Row': ExerciseGuideContent(
      overview:
          'A row for the lats and middle back. Do it as a one-arm dumbbell row '
          'with a hand on a bench, or as a seated cable row when the bench or '
          'dumbbells are busy. Log both here.',
      startingPosition:
          'Dumbbell: one knee and the same-side hand on a flat bench, back flat '
          'and parallel to the floor, the dumbbell hanging below your shoulder. '
          'Cable: sit tall with feet on the platform, knees soft, and hold the '
          'handle with arms straight.',
      steps: [
        'Set the shoulder blade back and brace your core.',
        'Pull the elbow back toward your hip (cable: both elbows past your '
            'sides), keeping the torso still.',
        'Squeeze the lats and mid back for a moment at the top.',
        'Lower slowly until the arm is straight and the shoulder blade stretches '
            'forward.',
      ],
      focusCues: [
        'Think “elbow to hip”, not “hand to chest”, to feel the lats.',
        'Feel the middle of your back squeeze at the end of each rep.',
      ],
      commonMistakes: [
        'Twisting the torso to swing the dumbbell up.',
        'Leaning far back on the cable row to move the weight.',
        'Shrugging the shoulder toward the ear.',
      ],
      safety: [
        'Keep your back flat and neutral; do not round to reach the weight.',
        'Choose a weight you can pause at the top.',
      ],
    ),
    'Straight-Arm Pulldown': ExerciseGuideContent(
      overview:
          'A cable isolation exercise for the lats. Keeping the arms long takes '
          'the biceps out so the lats pull the arms down.',
      startingPosition:
          'Face a high cable with a straight bar or rope. Step back, hinge '
          'slightly at the hips and hold the bar at about head height with arms '
          'almost straight.',
      steps: [
        'Brace your core and set your shoulders down.',
        'Sweep the bar down in an arc toward your thighs, keeping a fixed, slight '
            'bend in the elbows.',
        'Squeeze the lats when the bar reaches your thighs.',
        'Return slowly along the same arc until you feel a lat stretch.',
      ],
      focusCues: [
        'Feel the pull along the outer back, not in the triceps.',
        'Think of pushing the bar down with your armpits.',
      ],
      commonMistakes: [
        'Bending the elbows and turning it into a triceps pushdown.',
        'Rocking the torso to move the weight.',
      ],
      safety: [
        'Use a light, controllable load; this is a feel exercise.',
        'Keep a neutral spine in the hip hinge.',
      ],
    ),
    'Pull-Ups': ExerciseGuideContent(
      overview:
          'A bodyweight vertical pull for the lats and teres major, with the '
          'biceps and brachialis assisting. A regular exercise on Friday and an '
          'optional extra on other days.',
      startingPosition:
          'Hang from a bar with an overhand grip slightly wider than '
          'shoulder-width, arms straight and core braced.',
      steps: [
        'Pull the shoulders down and back to start the movement.',
        'Drive the elbows down toward your sides until your chin clears the bar.',
        'Lower slowly to straight arms.',
      ],
      focusCues: [
        'Feel the lats under the armpits doing the pulling.',
        'Think about pulling your elbows into your back pockets.',
      ],
      commonMistakes: [
        'Kicking or swinging to get up.',
        'Doing half reps without straightening the arms.',
      ],
      safety: [
        'Use an assisted machine or a band if you can’t do clean reps yet.',
        'Control the descent to protect the shoulders and elbows.',
      ],
    ),
    'T-Bar Row': ExerciseGuideContent(
      overview:
          'A standing, bent-over row with one end of a loaded bar (or a T-bar '
          'machine without a chest pad). It builds the mid back and lats, and '
          'your lower back works to hold the position.',
      startingPosition:
          'Straddle the bar with feet shoulder-width apart. Hinge at the hips '
          'with knees bent until your torso is about 45° to the floor, back flat, '
          'and grip the handle with arms straight.',
      steps: [
        'Brace your core and set the shoulder blades back.',
        'Row the handle toward your lower chest by driving the elbows back.',
        'Squeeze the shoulder blades together at the top.',
        'Lower under control to a full stretch without losing the hinge.',
      ],
      focusCues: [
        'Keep your chest proud so the mid back, not the arms, does the work.',
        'Hold the same torso angle from the first rep to the last.',
      ],
      commonMistakes: [
        'Standing up more with each rep to heave the weight.',
        'Rounding the lower back.',
        'Jerking the bar instead of pulling smoothly.',
      ],
      safety: [
        'Keep a flat back and braced core; lower the weight if your back rounds.',
        'Use plates small enough for a full range of motion.',
      ],
    ),
    'Dumbbell Shrugs': ExerciseGuideContent(
      overview: 'An isolation exercise for the upper trapezius.',
      startingPosition:
          'Stand tall with dumbbells at your sides, palms facing in.',
      steps: [
        'Lift the shoulders straight up toward the ears.',
        'Hold for one to two seconds.',
        'Lower slowly to a full stretch.',
      ],
      focusCues: [
        'Feel the upper traps; the arms stay straight like ropes.',
      ],
      commonMistakes: [
        'Rolling the shoulders in circles.',
        'Bending the elbows to help lift.',
      ],
      safety: [
        'Keep the neck neutral; don’t jut the chin forward.',
      ],
    ),
    'Reverse Pec Deck': ExerciseGuideContent(
      overview:
          'A machine isolation exercise for the rear delts that balances all the '
          'pressing work.',
      startingPosition:
          'Sit facing the pad with your chest against it. Hold the handles at '
          'shoulder height with arms extended and a slight elbow bend.',
      steps: [
        'Open the arms out wide in an arc.',
        'Pause when the arms are in line with your body.',
        'Return slowly.',
      ],
      focusCues: [
        'Feel the back of the shoulders; keep the arc wide.',
      ],
      commonMistakes: [
        'Squeezing the shoulder blades hard and turning it into a row.',
        'Using momentum.',
      ],
      safety: [
        'Use light loads and smooth reps.',
      ],
    ),

    // ------------------------------------------------------------ Forearms --
    'Wrist Curl': ExerciseGuideContent(
      overview:
          'Trains the wrist flexors on the palm side of the forearm, which '
          'support grip strength.',
      startingPosition:
          'Sit with forearms on your thighs or a bench, palms up and wrists just '
          'past the edge. Hold a light bar or dumbbells.',
      steps: [
        'Let the wrists lower slowly.',
        'Curl the wrists up as far as possible.',
        'Squeeze briefly, then lower under control.',
      ],
      focusCues: [
        'Feel the inner forearm working; only the wrists move.',
      ],
      commonMistakes: [
        'Lifting the forearms off the support.',
        'Using a weight too heavy for a full range of motion.',
      ],
      safety: [
        'Keep reps smooth to protect the wrist tendons.',
        'Stop if you feel joint pain rather than muscle fatigue.',
      ],
    ),
    'Reverse Wrist Curl': ExerciseGuideContent(
      overview:
          'Trains the wrist extensors on the back of the forearm, balancing grip '
          'work and supporting healthy elbows.',
      startingPosition:
          'Sit with forearms on your thighs or a bench, palms down and wrists '
          'just past the edge. Hold a light bar or dumbbells.',
      steps: [
        'Let the hands drop slowly.',
        'Lift the backs of the hands up as high as possible.',
        'Hold briefly and lower under control.',
      ],
      focusCues: [
        'Feel the outer forearm; keep the forearms pinned.',
      ],
      commonMistakes: [
        'Swinging the weight or moving the elbows.',
        'Going too heavy; the wrist extensors are small muscles.',
      ],
      safety: [
        'Use light loads.',
        'With existing elbow pain (tennis elbow), get professional advice first.',
      ],
    ),

    // --------------------------------------------------------------- Chest --
    'Incline Dumbbell Press': ExerciseGuideContent(
      overview:
          'Your main upper-chest exercise. Pressing on an incline shifts more work '
          'to the clavicular (upper) head of the pectoralis major, and dumbbells '
          'allow a natural path and a deep stretch.',
      startingPosition:
          'Set the bench to about 30°. Sit with the dumbbells on your thighs, '
          'lie back and bring them to chest level. Shoulder blades back and down, '
          'feet flat.',
      steps: [
        'Start with the dumbbells just outside the upper chest, elbows about '
            '45–60° from your torso.',
        'Press up and slightly inward until the arms are nearly straight over '
            'the upper chest.',
        'Lower slowly until you feel a stretch across the upper chest.',
        'Keep the shoulder blades pinned throughout.',
      ],
      focusCues: [
        'Drive from the upper chest, just under the collarbones.',
        'Think of bringing the upper arms together, not just pushing up.',
      ],
      commonMistakes: [
        'Setting the incline too steep, so the front delts take over.',
        'Flaring the elbows to 90°.',
        'Clanking the dumbbells together and losing tension at the top.',
      ],
      safety: [
        'Use a spotter when going heavy.',
        'Bring the dumbbells back to your thighs before sitting up.',
      ],
    ),
    'Incline Bench Press': ExerciseGuideContent(
      overview:
          'A barbell press on an incline bench emphasising the upper chest. On '
          'Saturday it takes the place of the incline dumbbell press.',
      startingPosition:
          'Set the bench to about 30°. Lie with eyes under the bar, grip slightly '
          'wider than shoulder-width, shoulder blades back and down.',
      steps: [
        'Unrack and lower the bar to the upper chest, just below the '
            'collarbones.',
        'Press up until the arms are straight over the upper chest.',
        'Control every descent.',
      ],
      focusCues: [
        'Drive the bar up from the upper chest.',
      ],
      commonMistakes: [
        'Bouncing the bar off the chest.',
        'Flaring the elbows to 90°.',
        'Using a bench angle that is too steep.',
      ],
      safety: [
        'Use safety arms or a spotter.',
        'Keep the thumbs wrapped around the bar.',
      ],
    ),
    'Flat Bench Press': ExerciseGuideContent(
      overview:
          'A barbell press on a flat bench that trains the chest as a whole, '
          'helped by the front delts and triceps.',
      startingPosition:
          'Lie with eyes under the bar and feet flat. Grip slightly wider than '
          'shoulder-width, pull the shoulder blades back and down, and unrack '
          'the bar over your shoulders.',
      steps: [
        'Lower the bar under control to the lower chest, elbows about 45–70° '
            'from your torso.',
        'Touch lightly without bouncing.',
        'Press up and slightly back toward your shoulders.',
      ],
      focusCues: [
        'Feel the chest stretch at the bottom and squeeze as you press.',
        'Keep the upper back tight against the bench.',
      ],
      commonMistakes: [
        'Bouncing the bar off the chest.',
        'Lifting the hips off the bench.',
        'Letting the wrists bend back.',
      ],
      safety: [
        'Use safety arms or a spotter.',
        'Keep the thumbs wrapped around the bar.',
      ],
    ),
    'Flat Dumbbell Press': ExerciseGuideContent(
      overview:
          'A dumbbell press on a flat bench that trains the whole chest, with a '
          'deeper stretch and freer path than a barbell.',
      startingPosition:
          'Lie on a flat bench with the dumbbells at chest level, shoulder blades '
          'back and down, feet flat.',
      steps: [
        'Press the dumbbells up and slightly together.',
        'Lower slowly to a comfortable stretch beside the chest.',
        'Keep the forearms vertical throughout.',
      ],
      focusCues: [
        'Squeeze the chest as the dumbbells rise.',
      ],
      commonMistakes: [
        'Lowering too deep and straining the shoulders.',
        'Letting the dumbbells drift apart or forward.',
      ],
      safety: [
        'Bring the dumbbells back to your thighs before sitting up.',
      ],
    ),
    'Decline Dumbbell Press': ExerciseGuideContent(
      overview:
          'A press with the head lower than the hips. The decline emphasises the '
          'lower (sternocostal) fibres of the chest.',
      startingPosition:
          'Secure your legs on a decline bench (about 15–30°). Hold the dumbbells '
          'over the lower chest, shoulder blades back and down.',
      steps: [
        'Lower the dumbbells to the sides of the lower chest.',
        'Press up and slightly together over the lower chest.',
        'Control the descent on every rep.',
      ],
      focusCues: [
        'Focus on the lower edge of the chest squeezing.',
      ],
      commonMistakes: [
        'Letting the dumbbells drift toward your face.',
        'Using too steep a decline.',
      ],
      safety: [
        'Get in and out of the bench carefully; ask someone to hand you the '
            'dumbbells if needed.',
        'If you feel pressure in your head, reduce the angle.',
      ],
    ),
    'Pec Deck Fly': ExerciseGuideContent(
      overview:
          'A machine fly that isolates the chest by bringing the arms together in '
          'an arc, without the triceps.',
      startingPosition:
          'Adjust the seat so the handles are at chest height. Sit with your back '
          'flat on the pad and a slight bend in the elbows.',
      steps: [
        'Squeeze the arms together in a wide arc in front of your chest.',
        'Hold the squeeze for a moment.',
        'Open slowly until you feel a stretch across the chest, without the '
            'shoulders rolling forward.',
      ],
      focusCues: [
        'Imagine hugging a large tree with your chest.',
      ],
      commonMistakes: [
        'Pushing with the hands instead of squeezing with the chest.',
        'Opening too far and straining the front of the shoulder.',
      ],
      safety: [
        'Keep the stretch within a comfortable range.',
        'Use light-to-moderate loads with control.',
      ],
    ),
    'Push-Ups': ExerciseGuideContent(
      overview:
          'A bodyweight press for the chest, triceps, front delts and serratus '
          'anterior. An optional daily extra.',
      startingPosition:
          'Hands slightly wider than shoulders, body in a straight line from head '
          'to heels, core and glutes tight.',
      steps: [
        'Lower your chest toward the floor with elbows about 45° from your body.',
        'Stop just above the floor.',
        'Push the floor away to return, letting the shoulder blades spread at '
            'the top.',
      ],
      focusCues: [
        'Feel the chest work while the body stays straight as a plank.',
      ],
      commonMistakes: [
        'Letting the hips sag.',
        'Flaring the elbows straight out.',
        'Doing half reps.',
      ],
      safety: [
        'Do them with hands on a bench if full reps are too hard.',
      ],
    ),

    // ----------------------------------------------------------- Shoulders --
    'Smith Machine Shoulder Press': ExerciseGuideContent(
      overview:
          'An overhead press on a guided bar that mainly trains the front delts, '
          'with help from the side delts and triceps.',
      startingPosition:
          'Set an upright bench under the bar so it lines up with your chin. Grip '
          'slightly wider than shoulders, forearms vertical.',
      steps: [
        'Unrack and lower the bar to about chin level.',
        'Press straight up until the arms are nearly straight.',
        'Lower under control back to chin level.',
      ],
      focusCues: [
        'Feel the front of the shoulders drive the bar up.',
      ],
      commonMistakes: [
        'Arching the lower back off the bench.',
        'Lowering the bar behind the neck.',
      ],
      safety: [
        'Set the Smith machine safety stops.',
        'Keep the ribs down and the core braced.',
      ],
    ),
    'Seated Dumbbell Shoulder Press': ExerciseGuideContent(
      overview:
          'An overhead press with dumbbells on an upright bench. It mainly trains '
          'the front delts, with the side delts and triceps helping, and each arm '
          'has to work on its own.',
      startingPosition:
          'Set the bench upright or nearly upright. Sit with your back against the '
          'pad, feet flat, and hold the dumbbells at shoulder height with palms '
          'facing forward.',
      steps: [
        'Brace your core and keep your back against the pad.',
        'Press the dumbbells up until the arms are nearly straight.',
        'Lower them under control back to shoulder height.',
      ],
      focusCues: [
        'Feel the front of the shoulders drive the weight up.',
        'Keep the forearms vertical under the dumbbells.',
      ],
      commonMistakes: [
        'Arching the lower back away from the pad.',
        'Clanking the dumbbells together at the top.',
        'Cutting the range short at the bottom.',
      ],
      safety: [
        'Get the dumbbells to shoulder height one at a time, using your knees.',
        'Choose a weight you can lower slowly.',
      ],
    ),
    'Machine Shoulder Press': ExerciseGuideContent(
      overview:
          'An overhead press on a guided machine. It trains the front delts with '
          'help from the side delts and triceps. Your plan keeps it moderate: stop '
          'a rep or two before failure.',
      startingPosition:
          'Adjust the seat so the handles start at about shoulder height. Sit with '
          'your back against the pad and feet flat.',
      steps: [
        'Grip the handles and brace your core.',
        'Press up in a smooth path until the arms are nearly straight.',
        'Lower under control until the handles are back at shoulder height.',
      ],
      focusCues: [
        'Feel the front of the shoulders do the pressing.',
        'Finish each set with a rep or two still in reserve.',
      ],
      commonMistakes: [
        'Pushing to failure when the plan says moderate.',
        'Arching the lower back to finish a rep.',
        'Letting the weight stack crash between reps.',
      ],
      safety: [
        'Set the seat height before loading the machine.',
        'Keep the ribs down and the core braced.',
      ],
    ),
    'Dumbbell Lateral Raise': ExerciseGuideContent(
      overview:
          'The main exercise for the side delts, which give your shoulders width.',
      startingPosition:
          'Stand tall with dumbbells at your sides, a slight bend in the elbows '
          'and the torso very slightly forward.',
      steps: [
        'Raise the arms out to the sides, leading with the elbows.',
        'Stop around shoulder height.',
        'Pause briefly, then lower slowly.',
      ],
      focusCues: [
        'Push the dumbbells out toward the walls rather than up.',
        'Feel the outer shoulder working, not the traps.',
      ],
      commonMistakes: [
        'Swinging or shrugging the weight up.',
        'Lifting the hands higher than the elbows.',
      ],
      safety: [
        'Use light weights; stop at shoulder height if you feel pinching.',
      ],
    ),

    // ---------------------------------------------------------------- Arms --
    'Preacher Curl': ExerciseGuideContent(
      overview:
          'A curl with the upper arms supported on an angled pad, which stops '
          'cheating and keeps tension on the biceps.',
      startingPosition:
          'Sit at the preacher bench with the backs of your upper arms flat on '
          'the pad. Hold an EZ bar or dumbbells with palms up.',
      steps: [
        'Curl the weight up while keeping the upper arms on the pad.',
        'Squeeze the biceps at the top.',
        'Lower slowly until the arms are almost straight.',
      ],
      focusCues: [
        'Feel the biceps shorten as you curl; keep the wrists neutral.',
      ],
      commonMistakes: [
        'Lifting the elbows off the pad.',
        'Dropping quickly into the bottom position.',
      ],
      safety: [
        'Keep a slight bend at the bottom; don’t let the elbow over-straighten.',
        'Use a weight you can lower under control.',
      ],
    ),
    'Barbell Curl': ExerciseGuideContent(
      overview:
          'A standing curl that trains both heads of the biceps with a stable, '
          'heavier load.',
      startingPosition:
          'Stand tall with feet hip-width apart, holding a barbell at '
          'shoulder-width with palms up.',
      steps: [
        'Keep the elbows at your sides and curl the bar toward your shoulders.',
        'Squeeze at the top.',
        'Lower under control to almost straight arms.',
      ],
      focusCues: [
        'Feel the biceps bend the elbow while the body stays still.',
      ],
      commonMistakes: [
        'Leaning back and swinging.',
        'Letting the elbows move forward.',
      ],
      safety: [
        'Brace your core to protect the lower back.',
        'Use an EZ bar if a straight bar strains your wrists.',
      ],
    ),
    'Hammer Curl': ExerciseGuideContent(
      overview:
          'A curl with a neutral (thumbs-up) grip that emphasises the brachialis '
          'and brachioradialis, building arm and forearm thickness.',
      startingPosition:
          'Stand with dumbbells at your sides, palms facing your body.',
      steps: [
        'Curl the dumbbells up, keeping the thumbs pointing up.',
        'Squeeze near the top.',
        'Lower slowly.',
      ],
      focusCues: [
        'Feel the outer upper arm and upper forearm working.',
      ],
      commonMistakes: [
        'Swinging the body.',
        'Turning the palms up during the rep.',
      ],
      safety: [
        'Don’t let the dumbbells swing forward.',
      ],
    ),
    'Triceps Pushdown': ExerciseGuideContent(
      overview:
          'A cable exercise for the triceps, especially the lateral and medial '
          'heads.',
      startingPosition:
          'Face a high cable with a bar or rope. Elbows tucked at your sides, '
          'forearms roughly parallel to the floor.',
      steps: [
        'Push the handle down until the arms are straight.',
        'Squeeze the triceps at the bottom.',
        'Let the forearms rise to just above parallel, elbows fixed.',
      ],
      focusCues: [
        'Feel the back of the arm squeeze at full extension.',
      ],
      commonMistakes: [
        'Letting the elbows drift forward or flare out.',
        'Leaning over the bar to push with body weight.',
      ],
      safety: [
        'Keep the wrists straight.',
      ],
    ),
    'Overhead Dumbbell Triceps Extension': ExerciseGuideContent(
      overview:
          'An overhead extension (your plan’s “Overhead Dumbbell Extension”) that '
          'puts the long head of the triceps in a stretched position.',
      startingPosition:
          'Sit on a bench with back support or stand tall. Hold one dumbbell with '
          'both hands overhead, arms straight.',
      steps: [
        'Keeping the upper arms close to your head, lower the dumbbell behind '
            'your head.',
        'Stop at a deep, comfortable stretch.',
        'Straighten the elbows to press the dumbbell back overhead.',
      ],
      focusCues: [
        'Feel the stretch along the back of the arm near the armpit.',
      ],
      commonMistakes: [
        'Letting the elbows flare wide.',
        'Arching the lower back.',
      ],
      safety: [
        'Use a weight you can control behind your head.',
        'Keep a firm grip on the dumbbell.',
      ],
    ),
    'Lying Dumbbell Triceps Extension': ExerciseGuideContent(
      overview:
          'A lying extension that trains all three triceps heads with the '
          'shoulders supported.',
      startingPosition:
          'Lie on a flat bench holding dumbbells above your shoulders, palms '
          'facing each other.',
      steps: [
        'Bend the elbows to lower the dumbbells beside your head.',
        'Keep the upper arms still and pointing up.',
        'Straighten the elbows to return.',
      ],
      focusCues: [
        'Only the forearms move; feel the triceps lengthen and contract.',
      ],
      commonMistakes: [
        'Moving the upper arms and turning it into a press.',
        'Lowering too fast.',
      ],
      safety: [
        'Use light loads and keep the dumbbells clear of your face.',
      ],
    ),

    // ---------------------------------------------------------------- Legs --
    'Barbell Back Squat': ExerciseGuideContent(
      overview:
          'A heavy compound lift for the quads and glutes, with the adductors, '
          'hamstrings and spinal erectors assisting.',
      startingPosition:
          'Rest the bar on your upper back (traps), not your neck. Feet about '
          'shoulder-width, toes slightly out, core braced.',
      steps: [
        'Bend at the hips and knees together and sit down between your heels.',
        'Keep the chest up and the knees tracking over the toes.',
        'Descend to at least parallel if your mobility allows.',
        'Drive up through the whole foot, keeping the torso angle steady.',
      ],
      focusCues: [
        'Feel the quads and glutes drive you up.',
      ],
      commonMistakes: [
        'Knees caving in.',
        'Heels lifting.',
        'Rounding the lower back at the bottom.',
      ],
      safety: [
        'Squat in a rack with safety bars set just below your lowest position.',
        'Leave 1–3 reps in reserve on heavy sets.',
      ],
    ),
    'Leg Press': ExerciseGuideContent(
      overview:
          'A machine press that trains the quads and glutes with less load on the '
          'spine than a squat.',
      startingPosition:
          'Sit with your back and hips flat against the pad and feet '
          'shoulder-width in the middle of the platform.',
      steps: [
        'Release the safeties and lower the platform by bending the knees.',
        'Lower until the knees reach about 90°, or as deep as you can keep your '
            'hips on the seat.',
        'Push through your feet to return without snapping the knees straight.',
      ],
      focusCues: [
        'Feel the front thighs and glutes drive the platform away.',
      ],
      commonMistakes: [
        'Letting the lower back curl off the pad at the bottom.',
        'Locking the knees forcefully.',
        'Knees caving in.',
      ],
      safety: [
        'Always use the safety stops.',
        'Keep the knees in line with the toes.',
      ],
    ),
    'Leg Extension': ExerciseGuideContent(
      overview: 'A machine isolation exercise for the quadriceps.',
      startingPosition:
          'Sit with your knee lined up with the machine’s pivot and the pad on '
          'your lower shin. Hold the handles.',
      steps: [
        'Straighten the knees to lift the pad.',
        'Squeeze the quads at the top for a moment.',
        'Lower slowly.',
      ],
      focusCues: [
        'Feel the front of the thighs contract.',
      ],
      commonMistakes: [
        'Kicking the weight up.',
        'Lifting the hips off the seat.',
      ],
      safety: [
        'Use a controlled tempo; reduce the load if your knees hurt.',
      ],
    ),
    'Seated Leg Curl': ExerciseGuideContent(
      overview:
          'A seated machine exercise that isolates the hamstrings by bending the '
          'knee. The seated position trains them with the hips bent, where they '
          'are under a good stretch.',
      startingPosition:
          'Sit with your knees lined up with the pivot, the thigh pad snug on '
          'your thighs and the lower pad behind your ankles.',
      steps: [
        'Curl your heels down and back as far as possible.',
        'Squeeze the hamstrings.',
        'Return slowly to the start.',
      ],
      focusCues: [
        'Feel the back of the thighs; keep the hips pressed into the seat.',
      ],
      commonMistakes: [
        'Lifting the hips.',
        'Letting the weight stack crash.',
      ],
      safety: [
        'Adjust the machine to your leg length before starting.',
      ],
    ),
    'Lying Leg Curl': ExerciseGuideContent(
      overview:
          'A face-down machine curl that isolates the hamstrings with the hips '
          'straight, complementing the seated version earlier in the workout.',
      startingPosition:
          'Lie face down with your knees just off the edge of the pad, lined up '
          'with the pivot, and the roller resting just above your heels. Hold the '
          'handles.',
      steps: [
        'Keep your hips pressed into the pad.',
        'Curl your heels toward your glutes as far as possible.',
        'Squeeze the hamstrings at the top.',
        'Lower slowly until the legs are nearly straight.',
      ],
      focusCues: [
        'Feel the back of the thighs, not the lower back.',
      ],
      commonMistakes: [
        'Lifting the hips off the pad to finish the rep.',
        'Dropping the weight quickly on the way down.',
      ],
      safety: [
        'Adjust the roller and pivot to your leg length before starting.',
        'Use a weight you can lower under control.',
      ],
    ),
    'Standing Calf Raise': ExerciseGuideContent(
      overview:
          'Trains the gastrocnemius with straight knees, with help from the '
          'soleus.',
      startingPosition:
          'Stand on the platform edge on the balls of your feet with the '
          'shoulder pads on. Knees straight but not locked.',
      steps: [
        'Lower your heels into a deep stretch.',
        'Rise onto your toes as high as possible.',
        'Pause at the top, then lower slowly.',
      ],
      focusCues: [
        'Feel the calves squeeze hard at the top.',
      ],
      commonMistakes: [
        'Bouncing out of the bottom.',
        'Bending the knees to help.',
      ],
      safety: [
        'Control the bottom stretch to protect the Achilles tendon.',
      ],
    ),
    'Hanging Leg Raise': ExerciseGuideContent(
      overview:
          'A core exercise done hanging from a bar. The abs curl the pelvis up '
          'while the hip flexors lift the legs.',
      startingPosition:
          'Hang from a pull-up bar with an overhand grip, arms straight, '
          'shoulders engaged and legs together.',
      steps: [
        'Brace your core and stop any swinging.',
        'Raise your legs (knees bent to start, straighter as you progress) '
            'while curling the pelvis up.',
        'Lower slowly to the start.',
      ],
      focusCues: [
        'Think of bringing the pelvis toward the ribs.',
      ],
      commonMistakes: [
        'Swinging to build momentum.',
        'Lifting only the legs while the lower back arches.',
      ],
      safety: [
        'Use bent knees until you can control straight legs.',
        'Step down safely if your grip fails.',
      ],
    ),
  };
}
