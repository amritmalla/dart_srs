import '../core/srs_rating.dart';

/// An adapter interface that maps custom study modal outcomes to [SRSRating] grades.
///
/// Implementations adapt specific study workflows (e.g. Flashcards, MCQ, Typing)
/// so that the core scheduling engine remains modality-agnostic.
abstract class StudyTypeAdapter<T> {
  /// Maps a modality-specific [outcome] to an [SRSRating].
  SRSRating mapOutcome(T outcome);
}
