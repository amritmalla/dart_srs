import 'srs_algorithm.dart';
import '../exceptions/srs_exceptions.dart';
import '../models/review_log.dart';
import '../models/scheduling_preview.dart';
import '../models/srs_card_state.dart';
import '../session/requeuing_strategy.dart';
import '../session/study_session.dart';
import '../storage/card_state_store.dart';
import '../storage/review_logger.dart';
import '../study_types/study_type_adapter.dart';

class SRSEngine<T> {
  final SRSAlgorithm algorithm;
  final StudyTypeAdapter<T> adapter;
  final CardStateStore store;
  final ReviewLogger? reviewLogger;

  SRSEngine({
    required this.algorithm,
    required this.adapter,
    required this.store,
    this.reviewLogger,
  });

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
      final log = ReviewLog(
        cardId: cardId,
        rating: rating,
        reviewedAt: DateTime.now(),
        previousStability: currentState.stability,
        previousDifficulty: currentState.difficulty,
        previousPhase: currentState.cardPhase,
        newStability: updatedState.stability,
        newDifficulty: updatedState.difficulty,
        newPhase: updatedState.cardPhase,
        newScheduledDays: updatedState.scheduledDays,
      );
      try {
        await reviewLogger!.logReview(log);
      } catch (_) {}
    }
    return updatedState;
  }

  Future<List<SRSCardState>> getDueCards() => store.getDueCards(DateTime.now());

  Future<SchedulingPreview> getSchedulingPreview(String cardId) async {
    final state = await store.getCardState(cardId);
    if (state == null) throw CardNotFoundException(cardId);
    return algorithm.getSchedulingPreview(state);
  }

  StudySession createSession(
    List<String> cardIds, {
    RequeuingStrategy? requeueingStrategy,
  }) {
    return StudySession(
      cardIds: cardIds,
      algorithm: algorithm,
      store: store,
      requeueingStrategy:
          requeueingStrategy ?? const DefaultRequeuingStrategy(),
      reviewLogger: reviewLogger,
    );
  }
}
