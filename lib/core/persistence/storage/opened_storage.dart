import 'app_storage.dart';

/// The storage chosen at startup, with an optional message for the user.
class OpenedStorage {
  const OpenedStorage(this.storage, {this.notice, this.isWarning = false});

  final AppStorage storage;

  /// Shown once after launch (e.g. "your workouts were moved ...").
  final String? notice;
  final bool isWarning;
}
