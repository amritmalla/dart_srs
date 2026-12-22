/// Pluggable spaced repetition (SRS) for Dart (Flutter-compatible, no Flutter SDK dependency).
///
/// Exports [SRSEngine], [FSRS6Algorithm], [SM2Algorithm], [StudySession], adapters, models, and
/// storage abstractions. For tests, use `package:dart_srs/testing.dart`.
library;

// Core
export 'src/core/srs_engine.dart';
export 'src/core/srs_algorithm.dart';
export 'src/core/srs_rating.dart';

// Algorithms
export 'src/algorithms/fsrs6/fsrs6_algorithm.dart';
export 'src/algorithms/fsrs6/fsrs6_config.dart';
export 'src/algorithms/fsrs6/fsrs6_constants.dart';
export 'src/algorithms/sm2/sm2_algorithm.dart';

// Study Type Adapters
export 'src/study_types/study_type_adapter.dart';
export 'src/study_types/flashcard_adapter.dart';
export 'src/study_types/mcq_adapter.dart';
export 'src/study_types/mixed_adapter.dart';
export 'src/study_types/typing_adapter.dart';
export 'src/study_types/typed_answer_checker.dart';
export 'src/study_types/true_false_adapter.dart';

// Models
export 'src/models/srs_card_state.dart';
export 'src/models/scheduling_preview.dart';
export 'src/models/review_log.dart';
export 'src/models/session_stats.dart';
export 'src/models/session_result.dart';
export 'src/models/outcomes.dart';

// Session
export 'src/session/study_session.dart';
export 'src/session/requeuing_strategy.dart';

// Storage
export 'src/storage/card_state_store.dart';
export 'src/storage/review_logger.dart';

// Statistics
export 'src/stats/review_stats.dart';

// Utils
export 'src/utils/interval_formatter.dart';

// Exceptions
export 'src/exceptions/srs_exceptions.dart';
