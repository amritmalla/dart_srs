import '../models/review_log.dart';

/// Interface for recording card review logs.
///
/// Implement this to keep an audit trail of study history, for example, to plot retention stats.
abstract class ReviewLogger {
  /// Records a single card [log] entry.
  Future<void> logReview(ReviewLog log);
}
