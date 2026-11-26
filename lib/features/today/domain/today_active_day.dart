/// The day the Today tab is showing.
///
/// Kept outside the widget tree because the tabs are rebuilt from scratch
/// whenever stored data changes (see `MainNavigationScreen`), which happens
/// right after a past workout is edited, logged or deleted. Without this the
/// Today tab would lose the day it was switched to and jump back to today.
///
/// The day is remembered together with the "today" it was chosen against, so
/// it is dropped once the real day changes (e.g. the app was left open past
/// midnight) instead of leaving the tab stuck on an older day.
class TodayActiveDay {
  TodayActiveDay._();

  static DateTime? _day;
  static DateTime? _asOfToday;

  /// The remembered day when it still belongs to [today], otherwise null.
  static DateTime? dayFor(DateTime today) {
    final day = _day;
    final asOf = _asOfToday;
    if (day == null || asOf == null) return null;
    if (!_isSameDay(asOf, _dateOnly(today))) return null;
    return day;
  }

  /// Remembers [day] as the day the Today tab is showing, as of [today].
  static void remember(DateTime day, {required DateTime today}) {
    _day = _dateOnly(day);
    _asOfToday = _dateOnly(today);
  }

  /// Forgets the remembered day (the tab then opens on today again).
  static void forget() {
    _day = null;
    _asOfToday = null;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
