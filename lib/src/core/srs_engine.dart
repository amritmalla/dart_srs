import 'srs_algorithm.dart';
import '../exceptions/srs_exceptions.dart';
import '../models/outcomes.dart';
import '../models/review_log.dart';
import '../models/scheduling_preview.dart';
import '../models/srs_card_state.dart';
import '../session/requeuing_strategy.dart';
import '../session/study_session.dart';
import '../storage/card_state_store.dart';
import '../storage/review_logger.dart';
import '../study_types/study_type_adapter.dart';

/// The central engine coordinating the spaced repetition algorithm, study type adapters, and storage.
///
/// Use [SRSEngine] to review individual cards, retrieve due cards, get scheduling previews,
/// or create study sessions.
class SRSEngine<T> {
  /// The spaced repetition scheduling algorithm instance.
  final SRSAlgorithm algorithm;

  /// The adapter mapping study outcome type [T] to rating values.
  final StudyTypeAdapter<T> adapter;

  /// The backing store managing card state persistence.
  final CardStateStore store;

  /// An optional logger to record card review history.
  final ReviewLogger? reviewLogger;

  /// Called when [reviewLogger] throws. The review itself is still saved.
  final void Function(Object error, StackTrace stackTrace)? onLogError;

  final DateTime Function() _clock;

  /// Creates an [SRSEngine] with an algorithm, adapter, store, and optional review logger.
  ///
  /// [clock] sets the time used for logs, due cards and sessions, and defaults to
  /// [DateTime.now]. Give the algorithm the same clock.
  SRSEngine({
    required this.algorithm,
    required this.adapter,
    required this.store,
    this.reviewLogger,
    this.onLogError,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Submits a review outcome for [cardId], updates card state, and persists changes.
  ///
  /// Optionally logs the review if [reviewLogger] is configured.
  /// Throws [CardNotFoundException] if the card does not exist in the store.
  Future<SRSCardState> reviewCard(String cardId, T outcome) async {
    final currentState = await store.getCardState(cardId);
    if (currentState == null) throw CardNotFoundException(cardId);
    final rating = adapter.mapOutcome(outcome);
    final updatedState = algorithm.calculateNextReview(
      currentState: currentState,
      rating: rating,
    );
    await store.saveCardState(updatedState);
    if (reviewLogger != null) {
      final details = outcome is StudyOutcome ? outcome : null;
      final log = ReviewLog(
        cardId: cardId,
        rating: rating,
        reviewedAt: _clock(),
        previousStability: currentState.stability,
        previousDifficulty: currentState.difficulty,
        previousPhase: currentState.cardPhase,
        newStability: updatedState.stability,
        newDifficulty: updatedState.difficulty,
        newPhase: updatedState.cardPhase,
        newScheduledDays: updatedState.scheduledDays,
        responseTimeMs: details?.responseTimeMs,
        studyType: details?.studyType,
      );
      try {
        await reviewLogger!.logReview(log);
      } catch (error, stackTrace) {
        onLogError?.call(error, stackTrace);
      }
    }
    return updatedState;
  }

  /// Retrieves all cards whose review `dueDate` is now or in the past.
  Future<List<SRSCardState>> getDueCards() => store.getDueCards(_clock());

  /// Returns a [SchedulingPreview] predicting intervals for all ratings for the card [cardId].
  ///
  /// Throws [CardNotFoundException] if the card is not found.
  Future<SchedulingPreview> getSchedulingPreview(String cardId) async {
    final state = await store.getCardState(cardId);
    if (state == null) throw CardNotFoundException(cardId);
    return algorithm.getSchedulingPreview(state);
  }

  /// Creates a [StudySession] to review a specified list of [cardIds].
  ///
  /// The session uses this engine's [adapter] for [StudySession.submitOutcome].
  /// Optionally accepts a custom [requeueingStrategy].
  StudySession<T> createSession(
    List<String> cardIds, {
    RequeuingStrategy? requeueingStrategy,
  }) {
    return StudySession<T>(
      cardIds: cardIds,
      algorithm: algorithm,
      store: store,
      requeueingStrategy:
          requeueingStrategy ?? const DefaultRequeuingStrategy(),
      reviewLogger: reviewLogger,
      onLogError: onLogError,
      adapter: adapter,
      clock: _clock,
    );
  }
}
