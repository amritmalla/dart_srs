import '../core/srs_rating.dart';

abstract class StudyTypeAdapter<T> {
  SRSRating mapOutcome(T outcome);
}
