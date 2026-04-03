import 'session_stats.dart';

class SessionResult {
  final SessionStats stats;
  final Duration duration;
  final int cardsReviewed;

  const SessionResult({
    required this.stats,
    required this.duration,
    required this.cardsReviewed,
  });
}
