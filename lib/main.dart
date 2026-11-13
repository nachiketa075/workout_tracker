import 'package:flutter/material.dart';
import 'app.dart';
import 'core/persistence/persistence_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Restore saved workouts, records, bodyweights and theme before first frame.
  await PersistenceService.instance.init();
  runApp(const WorkoutTrackerApp());
}
