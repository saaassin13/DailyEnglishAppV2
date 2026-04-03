class DateHelper {
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static DateTime weekStart(DateTime date) {
    final daysToSubtract = date.weekday - 1;
    return DateTime(date.year, date.month, date.day - daysToSubtract);
  }

  static DateTime monthStart(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  static int calculateStreak(List<DateTime> studyDays) {
    if (studyDays.isEmpty) return 0;

    final sorted = List<DateTime>.from(studyDays)
      ..sort((a, b) => b.compareTo(a));

    int streak = 1;
    final now = today();

    if (!isSameDay(sorted.first, now)) {
      final yesterday = now.subtract(const Duration(days: 1));
      if (!isSameDay(sorted.first, yesterday)) {
        return 0;
      }
    }

    for (int i = 0; i < sorted.length - 1; i++) {
      final diff = sorted[i].difference(sorted[i + 1]).inDays;
      if (diff == 1) {
        streak++;
      } else if (diff > 1) {
        break;
      }
    }

    return streak;
  }

  static String formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  static String formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}秒';
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    if (secs == 0) return '${minutes}分';
    return '${minutes}分${secs}秒';
  }

  static int calculateMaxStreak(List<DateTime> days) {
    if (days.isEmpty) return 0;
    int max = 0;
    int current = 0;
    final sorted = List<DateTime>.from(days)..sort();
    for (int i = 0; i < sorted.length; i++) {
      if (i == 0 || sorted[i].difference(sorted[i - 1]).inDays == 1) {
        current++;
        if (current > max) max = current;
      } else {
        current = 1;
      }
    }
    return max;
  }
}
