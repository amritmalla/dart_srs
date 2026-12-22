import '../core/srs_rating.dart';
import 'study_type_adapter.dart';

/// Combines several adapters, so one engine or session can mix study modes.
///
/// ```dart
/// final adapter = MixedAdapter()
///   ..add(const MCQAdapter())
///   ..add(const TypingAdapter());
/// ```
class MixedAdapter implements StudyTypeAdapter<Object> {
  final _mappers = <SRSRating? Function(Object)>[];

  /// Uses [adapter] for outcomes of type [T].
  ///
  /// If several adapters accept the same outcome, the first one added is used.
  void add<T extends Object>(StudyTypeAdapter<T> adapter) => _mappers.add(
    (outcome) => outcome is T ? adapter.mapOutcome(outcome) : null,
  );

  /// Maps [outcome] with the adapter added for its type.
  ///
  /// Throws an [ArgumentError] if there is none.
  @override
  SRSRating mapOutcome(Object outcome) {
    for (final map in _mappers) {
      final rating = map(outcome);
      if (rating != null) return rating;
    }
    throw ArgumentError('No adapter was added for ${outcome.runtimeType}.');
  }
}
