import '../core/srs_rating.dart';

enum TypingAccuracy { exact, close, wrong }

class FlashcardOutcome {
  final SRSRating rating;
  const FlashcardOutcome({required this.rating});
}

class MCQOutcome {
  final bool isCorrect;
  final int responseTimeMs;
  final int optionsCount;
  const MCQOutcome({
    required this.isCorrect,
    required this.responseTimeMs,
    required this.optionsCount,
  });
}

class TypingOutcome {
  final TypingAccuracy accuracy;
  final int? responseTimeMs;
  const TypingOutcome({required this.accuracy, this.responseTimeMs});
}

class TrueFalseOutcome {
  final bool isCorrect;
  final int responseTimeMs;
  const TrueFalseOutcome({
    required this.isCorrect,
    required this.responseTimeMs,
  });
}
