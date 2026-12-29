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
    'Pull-Ups': ExerciseGuideContent(
      overview:
          'A bodyweight vertical pull for the lats and teres major, with the '
          'biceps and brachialis assisting. Part of Monday’s workout and an '
          'optional extra on the other days.',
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
    'Chin-Ups': ExerciseGuideContent(
      overview:
          'A bodyweight vertical pull with the palms facing you. The underhand '
          'grip brings the biceps in more than a pull-up, so it trains the lats '
          'and biceps together.',
      startingPosition:
          'Hang from a bar with an underhand grip about shoulder-width apart, '
          'arms straight, legs still and core braced.',
      steps: [
        'Pull the shoulders down and back to start the movement.',
        'Drive the elbows down toward your sides until your chin clears the '
            'bar.',
        'Pause briefly at the top with the chest up.',
        'Lower slowly until the arms are straight again.',
      ],
      focusCues: [
        'Feel the lats under the armpits and the biceps working together.',
        'Think about pulling your chest up to the bar, not your chin over it.',
      ],
      commonMistakes: [
        'Kicking or swinging to get up.',
        'Doing half reps without straightening the arms at the bottom.',
        'Craning the neck to reach the bar.',
      ],
      safety: [
        'Use an assisted machine or a band if you can’t do clean reps yet.',
        'Control the descent to protect the elbows; stop if they ache.',
      ],
    ),
    'Seated Cable Row': ExerciseGuideContent(
      overview:
          'A seated cable row for the lats and middle back, on Friday. It is '
          'logged separately from Monday’s Dumbbell Row / Seated Cable Row.',
      startingPosition:
          'Sit tall on the bench with your feet on the platform and knees soft. '
          'Hold the handle with arms straight and your chest up.',
      steps: [
        'Set your shoulder blades back and brace your core.',
        'Pull the handle to your stomach, driving the elbows back past your '
            'sides.',
        'Squeeze your mid back for a moment.',
        'Let the arms straighten slowly and feel the shoulder blades stretch '
            'forward, keeping the torso upright.',
      ],
      focusCues: [
        'Think “elbows back”, not “hands in”, to feel the lats and mid back.',
        'Keep your torso still; only the arms and shoulder blades move.',
      ],
      commonMistakes: [
        'Leaning far back to move the weight.',
        'Rounding the lower back as the handle goes forward.',
        'Shrugging the shoulders toward the ears.',
      ],
      safety: [
        'Keep your back neutral throughout; lower the weight if it rounds.',
        'Choose a weight you can pause at your stomach.',
      ],
    ),
    'Dumbbell Rear Delt Fly': ExerciseGuideContent(
      overview:
          'A bent-over dumbbell fly for the rear delts, the back of the '
          'shoulders, which balances all the pressing work.',
      startingPosition:
          'Hold light dumbbells and hinge forward at the hips until your torso '
          'is nearly parallel to the floor, back flat and knees soft. Let the '
          'dumbbells hang below your chest with a slight bend in the elbows.',
      steps: [
        'Raise the arms out to the sides in a wide arc, leading with the '
            'elbows.',
        'Stop when the arms are about level with your body.',
        'Pause briefly, then lower slowly.',
      ],
      focusCues: [
        'Feel the back of the shoulders; keep the arc wide.',
        'Push the dumbbells out toward the walls rather than up.',
      ],
      commonMistakes: [
        'Squeezing the shoulder blades hard and turning it into a row.',
        'Standing up as you lift to swing the weight.',
        'Bending the elbows more and more during the set.',
      ],
      safety: [
        'Use light dumbbells and smooth reps.',
        'Keep a flat back in the hinge; rest your forehead on an incline '
            'bench if your lower back tires.',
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
    'Weighted Dips': ExerciseGuideContent(
      overview:
          'A heavy bodyweight press on parallel bars with extra weight from a '
          'dip belt or a dumbbell held between the feet. Leaning forward puts '
          'the emphasis on the lower chest, with the triceps and front delts '
          'helping. Log only the weight you add, not your bodyweight.',
      startingPosition:
          'Attach the weight, then grip the bars and press up until your arms '
          'are straight and your shoulders are down, away from your ears. Bend '
          'the knees slightly and lean the torso a little forward.',
      steps: [
        'Lower yourself by bending the elbows, keeping them at about 45° from '
            'your body.',
        'Stop when you feel a stretch in the lower chest, about when the upper '
            'arms are parallel to the floor.',
        'Press back up until the arms are straight, keeping the forward lean.',
      ],
      focusCues: [
        'Feel the lower edge of the chest stretch at the bottom and drive you '
            'up.',
        'Keep the shoulders pulled down throughout.',
      ],
      commonMistakes: [
        'Dropping too deep, so the shoulders roll forward.',
        'Staying bolt upright, which turns it into a triceps exercise.',
        'Swinging the legs or bouncing out of the bottom.',
        'Adding weight before you can do clean bodyweight reps.',
      ],
      safety: [
        'Master bodyweight dips first, then add weight in small steps.',
        'Stop if you feel pain at the front of the shoulder, and reduce the '
            'depth next time.',
        'Step down from the bars carefully with the weight still attached.',
      ],
    ),
    'Push-Ups': ExerciseGuideContent(
      overview:
          'A bodyweight press for the chest, triceps, front delts and serratus '
          'anterior. Part of Saturday’s workout, where you stop 1–2 reps before '
          'failure, and an optional extra on the other days.',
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
    'Dumbbell Shoulder Press': ExerciseGuideContent(
      overview:
          'An overhead press with dumbbells. It mainly trains the front delts, '
          'with the side delts and triceps helping, and each arm has to work on '
          'its own. Your plan keeps it moderate: stop a rep or two before '
          'failure.',
      startingPosition:
          'Sit on an upright bench with your back against the pad and feet flat, '
          'holding the dumbbells at shoulder height with palms facing forward.',
      steps: [
        'Brace your core and keep your back against the pad.',
        'Press the dumbbells up in a smooth path until the arms are nearly straight.',
        'Lower them under control back to shoulder height.',
      ],
      focusCues: [
        'Feel the front of the shoulders drive the weight up.',
        'Finish each set with a rep or two still in reserve.',
      ],
      commonMistakes: [
        'Pushing to failure when the plan says moderate.',
        'Arching the lower back away from the pad.',
        'Clanking the dumbbells together at the top.',
      ],
      safety: [
        'Get the dumbbells to shoulder height one at a time, using your knees.',
        'Choose a weight you can lower slowly.',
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
    'Seated Calf Raise': ExerciseGuideContent(
      overview:
          'A seated machine exercise for the calves. With the knees bent, the '
          'soleus does most of the work, with help from the gastrocnemius.',
      startingPosition:
          'Sit with the balls of your feet on the platform edge and the knee '
          'pad snug on your lower thighs. Release the safety lever.',
      steps: [
        'Lower your heels into a deep stretch.',
        'Push up onto the balls of your feet as high as possible.',
        'Pause at the top, then lower slowly.',
      ],
      focusCues: [
        'Feel the calves squeeze hard at the top.',
      ],
      commonMistakes: [
        'Bouncing out of the bottom.',
        'Lifting the weight with the thighs instead of the ankles.',
      ],
      safety: [
        'Control the bottom stretch to protect the Achilles tendon.',
        'Re-engage the safety lever before getting off the machine.',
      ],
    ),
    'Bodyweight Squats': ExerciseGuideContent(
      overview:
          'A light, high-rep squat with no added weight to finish leg day. It '
          'keeps blood flowing through the quads and glutes and practises a '
          'clean squat pattern.',
      startingPosition:
          'Stand with feet about shoulder-width apart, toes turned slightly '
          'out. Hold your arms out in front or clasp your hands at your chest.',
      steps: [
        'Bend at the hips and knees together and sit down between your heels.',
        'Go as deep as you can while keeping your heels down and chest up.',
        'Stand back up by driving through the whole foot.',
        'Keep a steady rhythm; don’t rest at the top.',
      ],
      focusCues: [
        'Feel the quads and glutes do the work on the way up.',
        'Push your knees out in line with your toes.',
      ],
      commonMistakes: [
        'Knees caving in as you stand up.',
        'Heels lifting off the floor.',
        'Rushing so the reps get shallower as you tire.',
      ],
      safety: [
        'Squat only as deep as you can with a flat back and heels down.',
        'Stop if you feel sharp knee pain.',
      ],
    ),
    'Walking Lunges': ExerciseGuideContent(
      overview:
          'Alternating forward lunges that travel across the floor. They train '
          'the quads and glutes one leg at a time, with the hamstrings and '
          'inner thighs helping, and challenge your balance. The reps are per '
          'leg.',
      startingPosition:
          'Stand tall with feet hip-width apart, holding dumbbells at your sides '
          'or with your hands on your hips. Leave a clear path in front of you.',
      steps: [
        'Take a long step forward and lower your back knee toward the floor.',
        'Stop just before the knee touches, with the front shin roughly '
            'vertical.',
        'Drive through the front heel to stand and bring the back foot '
            'forward into the next step.',
        'Alternate legs until each leg has done its reps.',
      ],
      focusCues: [
        'Feel the front leg’s glute and quad push you up.',
        'Keep your torso upright and your hips level.',
      ],
      commonMistakes: [
        'Taking short steps, so the front knee shoots far past the toes.',
        'Letting the front knee cave inward.',
        'Leaning forward and pushing off the back foot.',
      ],
      safety: [
        'Use a clear, flat path and start without weights.',
        'Shorten the step or switch to static lunges if your balance is off.',
      ],
    ),

    // ---------------------------------------------------------------- Core --
    'Plank': ExerciseGuideContent(
      overview:
          'A timed hold that trains the abs and deep core to keep your spine '
          'steady. Log the seconds you hold in the reps field.',
      startingPosition:
          'Rest on your forearms and toes, elbows under your shoulders, body in '
          'a straight line from head to heels.',
      steps: [
        'Brace your abs as if about to be poked in the stomach.',
        'Squeeze your glutes and tuck the pelvis slightly.',
        'Hold the position and breathe steadily for the set time.',
        'Rest, then repeat for the remaining sets.',
      ],
      focusCues: [
        'Feel the front of the stomach working, not the lower back.',
        'Push the floor away with your forearms.',
      ],
      commonMistakes: [
        'Letting the hips sag toward the floor.',
        'Lifting the hips high into an inverted V.',
        'Holding your breath.',
      ],
      safety: [
        'Stop the set if your lower back starts to ache.',
        'Drop to your knees to hold good form when you tire.',
      ],
    ),
    'Side Plank': ExerciseGuideContent(
      overview:
          'A timed hold on one side that trains the obliques and keeps the '
          'trunk steady sideways. The time is per side: hold one side, then the '
          'other, and log the seconds per side in the reps field.',
      startingPosition:
          'Lie on your side with your elbow under your shoulder and your feet '
          'stacked, or staggered for more balance.',
      steps: [
        'Lift your hips until your body forms a straight line from head to '
            'feet.',
        'Hold for the set time, breathing steadily.',
        'Lower with control, then switch sides and hold for the same time.',
      ],
      focusCues: [
        'Feel the side of the waist nearest the floor working.',
        'Push your hips up and slightly forward.',
      ],
      commonMistakes: [
        'Letting the hips drop toward the floor.',
        'Rolling the chest forward or back.',
        'Shrugging the supporting shoulder toward the ear.',
      ],
      safety: [
        'Keep the elbow directly under the shoulder to protect it.',
        'Bend the bottom knee to the floor if the full version is too hard.',
      ],
    ),
    'Crunches': ExerciseGuideContent(
      overview:
          'A short-range curl that trains the abs (rectus abdominis) by '
          'bending the upper spine, with the obliques helping.',
      startingPosition:
          'Lie on your back with knees bent and feet flat on the floor. Rest '
          'your fingertips lightly behind your ears or cross your arms over '
          'your chest.',
      steps: [
        'Breathe out and curl your head and shoulders off the floor, bringing '
            'your ribs toward your hips.',
        'Pause and squeeze your abs at the top.',
        'Lower slowly until your shoulders touch the floor.',
      ],
      focusCues: [
        'Feel the abs shorten; think of curling, not sitting up.',
        'Keep your lower back on the floor throughout.',
      ],
      commonMistakes: [
        'Pulling on your head with your hands.',
        'Swinging up using momentum.',
        'Sitting all the way up, which shifts work to the hip flexors.',
      ],
      safety: [
        'Keep your neck relaxed and your chin slightly tucked.',
        'Move slowly; speed is not the goal.',
      ],
    ),
    'Lying Leg Raise': ExerciseGuideContent(
      overview:
          'A leg raise on the floor that trains the abs, especially toward the '
          'lower part, with the hip flexors lifting the legs.',
      startingPosition:
          'Lie on your back with legs straight, or with a slight knee bend, and '
          'your hands flat beside you or under your hips.',
      steps: [
        'Press your lower back into the floor and brace your abs.',
        'Raise your legs until they point roughly at the ceiling.',
        'Curl your pelvis slightly off the floor at the top.',
        'Lower your legs slowly, stopping before the lower back arches.',
      ],
      focusCues: [
        'Feel the lower abs curl your pelvis up, not just the legs lifting.',
        'Keep your lower back in contact with the floor as the legs lower.',
      ],
      commonMistakes: [
        'Arching the lower back as the legs come down.',
        'Dropping the legs quickly.',
        'Swinging the legs up with momentum.',
      ],
      safety: [
        'Bend your knees more if your lower back lifts off the floor.',
        'Stop if you feel lower-back pain.',
      ],
    ),
    'Hanging Knee Raise': ExerciseGuideContent(
      overview:
          'A hanging core exercise that trains the abs, with the hip flexors '
          'helping, and also builds grip.',
      startingPosition:
          'Hang from a pull-up bar with an overhand grip, arms straight, '
          'shoulders slightly engaged and legs still.',
      steps: [
        'Brace your abs and stop any swinging.',
        'Bring your knees up toward your chest, curling your pelvis toward '
            'your ribs.',
        'Pause briefly at the top.',
        'Lower your legs slowly until they hang straight.',
      ],
      focusCues: [
        'Feel the abs curl your pelvis up; the knees just follow.',
        'Keep the upper body still.',
      ],
      commonMistakes: [
        'Swinging the body to get the knees up.',
        'Only lifting the thighs without curling the pelvis.',
        'Dropping the legs quickly.',
      ],
      safety: [
        'Use straps or a captain’s chair if your grip gives out first.',
        'Step down carefully at the end of the set.',
      ],
    ),
  };
}
