/// Resolves human due labels such as "Tomorrow · 3 PM", "Tonight", or
/// "6 PM" into concrete future [DateTime] timestamps for reminders.
class DueDateResolver {
  const DueDateResolver();

  static final RegExp _timePattern = RegExp(
    r'\b(\d{1,2})(?::(\d{2}))?\s*(AM|PM)?\b',
    caseSensitive: false,
  );

  static const Map<String, int> _weekdays = {
    'monday': DateTime.monday,
    'tuesday': DateTime.tuesday,
    'wednesday': DateTime.wednesday,
    'thursday': DateTime.thursday,
    'friday': DateTime.friday,
    'saturday': DateTime.saturday,
    'sunday': DateTime.sunday,
  };

  DateTime? resolve(String? dueLabel, {DateTime? now}) {
    if (dueLabel == null || dueLabel.trim().isEmpty) return null;
    final ref = now ?? DateTime.now();
    final lower = dueLabel.toLowerCase().trim();

    var targetDate = DateTime(ref.year, ref.month, ref.day);
    var defaultHour = 9;
    var defaultMinute = 0;
    var hasExplicitDay = false;

    if (lower.contains('tomorrow')) {
      targetDate = targetDate.add(const Duration(days: 1));
      hasExplicitDay = true;
    } else if (lower.contains('today')) {
      hasExplicitDay = true;
    } else if (lower.contains('tonight') || lower.contains('this evening')) {
      defaultHour = 19;
      hasExplicitDay = true;
    } else if (lower.contains('this afternoon')) {
      defaultHour = 15;
      hasExplicitDay = true;
    } else if (lower.contains('this morning')) {
      defaultHour = 9;
      hasExplicitDay = true;
    } else if (lower.contains('next week')) {
      final daysUntilMonday = (DateTime.monday - ref.weekday + 7) % 7;
      targetDate = targetDate.add(
        Duration(days: daysUntilMonday == 0 ? 7 : daysUntilMonday),
      );
      hasExplicitDay = true;
    } else if (lower.contains('weekend')) {
      final daysUntilSat = (DateTime.saturday - ref.weekday + 7) % 7;
      targetDate = targetDate.add(
        Duration(days: daysUntilSat == 0 ? 7 : daysUntilSat),
      );
      defaultHour = 10;
      hasExplicitDay = true;
    } else {
      for (final entry in _weekdays.entries) {
        if (lower.contains(entry.key)) {
          var delta = (entry.value - ref.weekday + 7) % 7;
          if (delta == 0) delta = 7;
          targetDate = targetDate.add(Duration(days: delta));
          hasExplicitDay = true;
          break;
        }
      }
    }

    int? hour;
    int minute = 0;
    final timeMatch = _timePattern.firstMatch(lower);
    if (timeMatch != null) {
      final parsedHour = int.tryParse(timeMatch.group(1) ?? '');
      final parsedMinute = int.tryParse(timeMatch.group(2) ?? '0') ?? 0;
      final meridiem = (timeMatch.group(3) ?? '').toUpperCase();

      if (parsedHour != null &&
          parsedHour >= 0 &&
          parsedHour <= 23 &&
          parsedMinute >= 0 &&
          parsedMinute < 60) {
        if (meridiem == 'PM' && parsedHour < 12) {
          hour = parsedHour + 12;
        } else if (meridiem == 'AM' && parsedHour == 12) {
          hour = 0;
        } else {
          hour = parsedHour;
        }
        minute = parsedMinute;
      }
    }

    if (!hasExplicitDay && hour == null) {
      return null;
    }

    var resolved = DateTime(
      targetDate.year,
      targetDate.month,
      targetDate.day,
      hour ?? defaultHour,
      hour != null ? minute : defaultMinute,
    );

    // If only a clock time (e.g. "6 PM") was given and it already passed today,
    // roll to tomorrow; if "Today · 9 AM" already passed, nudge 15m ahead if same day.
    if (!resolved.isAfter(ref)) {
      if (!hasExplicitDay) {
        resolved = resolved.add(const Duration(days: 1));
      } else if (lower.contains('today') &&
          hour == null &&
          ref.hour < 21) {
        resolved = ref.add(const Duration(hours: 1));
      } else {
        return null;
      }
    }

    return resolved;
  }
}
