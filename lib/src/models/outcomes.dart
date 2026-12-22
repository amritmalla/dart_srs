import '../core/srs_rating.dart';

/// What an outcome tells the review log about itself.
///
/// The built-in outcomes implement this. A custom outcome can too; one that does
/// not still works, but its reviews are logged without a study type.
abstract interface class StudyOutcome {
  /// A stable name for the study mode, such as `mcq`. Saved in review logs.
  String get studyType;

  /// The time taken to answer in milliseconds, if measured.
  int? get responseTimeMs;
}

/// The level of typing accuracy for a typing study session.
///
/// `TypedAnswerChecker` can work this out from the typed text.
enum TypingAccuracy {
  /// The input exactly matched the correct answer.
  exact,

  /// The input was close enough to the correct answer to be counted as near-correct.
  close,

  /// The input was incorrect.
  wrong,
}

/// The outcome of a flashcard review.
class FlashcardOutcome implements StudyOutcome {
  @override
  String get studyType => 'flashcard';

  /// The rating selected by the user.
  final SRSRating rating;

  /// The optional response time in milliseconds.
  @override
  final int? responseTimeMs;

  /// Creates a [FlashcardOutcome] with a given rating and optional response time.
  const FlashcardOutcome({required this.rating, this.responseTimeMs});
}

/// The outcome of a Multiple Choice Question (MCQ) review.
class MCQOutcome implements StudyOutcome {
  @override
  String get studyType => 'mcq';

  /// Whether the selected option was correct.
  final bool isCorrect;

  /// The time taken in milliseconds to submit the response.
  @override
  final int responseTimeMs;

  /// The total number of choices available for the question.
  final int optionsCount;

  /// Creates an [MCQOutcome] with correct status, response time, and option count.
  const MCQOutcome({
    required this.isCorrect,
    required this.responseTimeMs,
    required this.optionsCount,
  });
}

/// The outcome of a typing review.
class TypingOutcome implements StudyOutcome {
  @override
  String get studyType => 'typing';

  /// The accuracy of the typed input.
  final TypingAccuracy accuracy;

  /// The optional response time in milliseconds.
  @override
  final int? responseTimeMs;

  /// Creates a [TypingOutcome] with a given accuracy and optional response time.
  const TypingOutcome({required this.accuracy, this.responseTimeMs});
}

/// The outcome of a True/False review.
class TrueFalseOutcome implements StudyOutcome {
  @override
  String get studyType => 'trueFalse';

  /// Whether the user answered correctly.
  final bool isCorrect;

  /// The response time in milliseconds.
  @override
  final int responseTimeMs;

  /// Creates a [TrueFalseOutcome] with a correct status and response time.
  const TrueFalseOutcome({
    required this.isCorrect,
    required this.responseTimeMs,
  });
}
