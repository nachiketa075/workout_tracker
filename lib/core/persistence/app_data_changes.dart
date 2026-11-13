/// Lightweight hook the data repositories call after every mutation.
///
/// [PersistenceService] registers itself as the [listener] so any change to
/// workouts, logged sets, personal records, bodyweight entries, or theme
/// settings is written to local storage. When no listener is attached
/// (e.g. in unit tests), notifications are a no-op.
abstract final class AppDataChanges {
  /// Invoked after a repository mutation. Set by [PersistenceService.init].
  static void Function()? listener;

  /// Notifies the attached listener, if any, that app data changed.
  static void notify() => listener?.call();
}
