/// A preview of the next scheduled intervals if a card is graded with each rating.
class SchedulingPreview {
  /// A human-readable string interval for the Again rating (e.g. '10m', '1d').
  final String againInterval;

  /// A human-readable string interval for the Hard rating.
  final String hardInterval;

  /// A human-readable string interval for the Good rating.
  final String goodInterval;

  /// A human-readable string interval for the Easy rating.
  final String easyInterval;

  /// The raw schedule duration in days for the Again rating.
  final double againDays;

  /// The raw schedule duration in days for the Hard rating.
  final double hardDays;

  /// The raw schedule duration in days for the Good rating.
  final double goodDays;

  /// The raw schedule duration in days for the Easy rating.
  final double easyDays;

  /// Creates a [SchedulingPreview] with formatted intervals and day values.
  const SchedulingPreview({
    required this.againInterval,
    required this.hardInterval,
    required this.goodInterval,
    required this.easyInterval,
    required this.againDays,
    required this.hardDays,
    required this.goodDays,
    required this.easyDays,
  });
}
