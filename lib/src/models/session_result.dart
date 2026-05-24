import 'session_stats.dart';

/// The final outcome result summarizing a completed study session.
class SessionResult {
  /// The detailed stats tracking rating counts and timing.
  final SessionStats stats;

  /// The active elapsed duration of the study session.
  final Duration duration;

  /// The total number of unique cards that were successfully completed in this session.
  final int cardsReviewed;

  /// Creates a [SessionResult] summarizing study session statistics.
  const SessionResult({
    required this.stats,
    required this.duration,
    required this.cardsReviewed,
  });
}
