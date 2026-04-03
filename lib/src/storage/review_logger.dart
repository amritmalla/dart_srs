import '../models/review_log.dart';

abstract class ReviewLogger {
  Future<void> logReview(ReviewLog log);
}
