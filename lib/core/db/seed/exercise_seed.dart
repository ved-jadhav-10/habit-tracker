import '../tables/workouts.dart';

typedef SeedExercise = ({String name, String muscle, ExerciseKind kind});

SeedExercise _s(String name, String muscle) => (name: name, muscle: muscle, kind: ExerciseKind.strength);
SeedExercise _c(String name) => (name: name, muscle: 'cardio', kind: ExerciseKind.cardio);

/// Exercises added on first launch.
final seedExercises = <SeedExercise>[
  _s('Bench press', 'chest'),
  _s('Incline dumbbell press', 'chest'),
  _s('Push-up', 'chest'),
  _s('Chest fly', 'chest'),
  _s('Dip', 'chest'),
  _s('Deadlift', 'back'),
  _s('Pull-up', 'back'),
  _s('Barbell row', 'back'),
  _s('Lat pulldown', 'back'),
  _s('Seated cable row', 'back'),
  _s('Squat', 'legs'),
  _s('Front squat', 'legs'),
  _s('Leg press', 'legs'),
  _s('Romanian deadlift', 'legs'),
  _s('Lunge', 'legs'),
  _s('Leg curl', 'legs'),
  _s('Leg extension', 'legs'),
  _s('Calf raise', 'legs'),
  _s('Hip thrust', 'legs'),
  _s('Overhead press', 'shoulders'),
  _s('Lateral raise', 'shoulders'),
  _s('Face pull', 'shoulders'),
  _s('Rear delt fly', 'shoulders'),
  _s('Barbell curl', 'arms'),
  _s('Dumbbell curl', 'arms'),
  _s('Hammer curl', 'arms'),
  _s('Triceps pushdown', 'arms'),
  _s('Skull crusher', 'arms'),
  _s('Plank', 'core'),
  _s('Crunch', 'core'),
  _s('Hanging leg raise', 'core'),
  _s('Russian twist', 'core'),
  _c('Running'),
  _c('Cycling'),
  _c('Walking'),
  _c('Rowing'),
  _c('Swimming'),
  _c('Jump rope'),
  _c('Elliptical'),
  _c('Stair climber'),
];

const muscleGroups = ['chest', 'back', 'legs', 'shoulders', 'arms', 'core', 'cardio', 'other'];
