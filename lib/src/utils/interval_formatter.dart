/// Helper class to format days-based review intervals into concise, human-readable strings.
class IntervalFormatter {
  IntervalFormatter._();

  /// Formats [days] (or fraction of days) into a concise string representation (e.g. '10s', '15m', '4h', '3d', '2mo', '1y').
  static String format(double days) {
    if (days <= 0) return '0s';

    final totalSeconds = days * 86400;
    final totalMinutes = days * 1440;
    final totalHours = days * 24;

    if (totalMinutes < 1) {
      return '${totalSeconds.round()}s';
    }
    if (totalHours < 1) {
      return '${totalMinutes.round()}m';
    }
    if (days < 1) {
      return '${totalHours.round()}h';
    }
    if (days < 30) {
      return '${days.round()}d';
    }
    if (days < 365) {
      final months = days / 30;
      return '${months.round()}mo';
    }
    final years = days / 365;
    if ((years * 10).round() % 10 == 0) {
      return '${years.round()}y';
    }
    return '${(years * 10).round() / 10}y';
  }
}
